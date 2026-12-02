import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/formato.dart';
import 'models.dart';

/// Cache SQLite do catálogo: busca e fichas funcionam sem rede.
class CatalogoLocal {
  Database? _db;

  Future<Database> get _banco async {
    final atual = _db;
    if (atual != null) return atual;
    final caminho = p.join(await getDatabasesPath(), 'plantigia.db');
    final aberto = await openDatabase(
      caminho,
      version: 1,
      onCreate: (db, versao) async {
        await db.execute('''
          CREATE TABLE planta (
            id INTEGER PRIMARY KEY,
            nome_popular TEXT NOT NULL,
            nome_cientifico TEXT NOT NULL,
            busca TEXT NOT NULL,
            dados TEXT NOT NULL,
            completa INTEGER NOT NULL DEFAULT 0,
            atualizado_em INTEGER NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_planta_busca ON planta (busca)');
      },
    );
    _db = aberto;
    return aberto;
  }

  Map<String, Object?> _linha(Planta planta) => {
        'id': planta.id,
        'nome_popular': planta.nomePopular,
        'nome_cientifico': planta.nomeCientifico,
        'busca': normalizar('${planta.nomePopular} ${planta.nomeCientifico}'),
        'dados': jsonEncode(planta.toJson()),
        'completa': planta.completa ? 1 : 0,
        'atualizado_em': DateTime.now().millisecondsSinceEpoch,
      };

  /// Salva resumos sem sobrescrever fichas completas já guardadas.
  Future<void> salvarResumos(List<Planta> plantas) async {
    if (plantas.isEmpty) return;
    final db = await _banco;
    final batch = db.batch();
    for (final planta in plantas) {
      final linha = _linha(planta);
      batch.insert('planta', linha, conflictAlgorithm: ConflictAlgorithm.ignore);
      batch.update('planta', linha, where: 'id = ? AND completa = 0', whereArgs: [planta.id]);
    }
    await batch.commit(noResult: true);
  }

  Future<void> salvarCompleta(Planta planta) async {
    final db = await _banco;
    await db.insert('planta', _linha(planta), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> remover(int id) async {
    final db = await _banco;
    await db.delete('planta', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Planta>> buscar(String termo, {int limite = 20, int offset = 0}) async {
    final db = await _banco;
    final t = normalizar(termo.trim());
    final linhas = await db.query(
      'planta',
      where: t.isEmpty ? null : 'busca LIKE ?',
      whereArgs: t.isEmpty ? null : ['%$t%'],
      orderBy: 'nome_popular COLLATE NOCASE',
      limit: limite,
      offset: offset,
    );
    return linhas.map(_planta).toList();
  }

  Future<int> contar(String termo) async {
    final db = await _banco;
    final t = normalizar(termo.trim());
    final r = await db.rawQuery(
      t.isEmpty
          ? 'SELECT COUNT(*) AS total FROM planta'
          : 'SELECT COUNT(*) AS total FROM planta WHERE busca LIKE ?',
      t.isEmpty ? null : ['%$t%'],
    );
    return Sqflite.firstIntValue(r) ?? 0;
  }

  Future<Planta?> obter(int id) async {
    final db = await _banco;
    final linhas = await db.query('planta', where: 'id = ?', whereArgs: [id], limit: 1);
    if (linhas.isEmpty) return null;
    return _planta(linhas.first);
  }

  Planta _planta(Map<String, Object?> linha) {
    final dados = Map<String, dynamic>.from(jsonDecode(linha['dados'] as String) as Map);
    return Planta.fromJson(dados);
  }
}
