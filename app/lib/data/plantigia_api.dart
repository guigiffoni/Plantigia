import 'dart:convert';
import 'dart:typed_data';

import '../core/api_client.dart';
import 'models.dart';

/// Todas as rotas descritas em docs/api-contract.md.
class PlantigiaApi {
  PlantigiaApi(this.client);

  final ApiClient client;

  Future<Map<String, dynamic>> _get(String path, {Map<String, dynamic>? query}) =>
      client.executar(() async {
        final r = await client.dio.get<dynamic>(path, queryParameters: query);
        return Map<String, dynamic>.from(r.data as Map);
      });

  Future<Map<String, dynamic>> _post(String path, Object? body) => client.executar(() async {
        final r = await client.dio.post<dynamic>(path, data: body);
        return r.data is Map ? Map<String, dynamic>.from(r.data as Map) : <String, dynamic>{};
      });

  Future<Map<String, dynamic>> _put(String path, Object? body) => client.executar(() async {
        final r = await client.dio.put<dynamic>(path, data: body);
        return r.data is Map ? Map<String, dynamic>.from(r.data as Map) : <String, dynamic>{};
      });

  Future<Map<String, dynamic>> _patch(String path, Object? body) => client.executar(() async {
        final r = await client.dio.patch<dynamic>(path, data: body);
        return Map<String, dynamic>.from(r.data as Map);
      });

  Future<void> _delete(String path) => client.executar(() async {
        await client.dio.delete<dynamic>(path);
      });

  // ── Saúde
  Future<StatusApi> health() async => StatusApi.fromJson(await _get('/health'));

  // ── Autenticação
  Future<Sessao> registrar({
    required String nome,
    required String username,
    required String senha,
  }) async =>
      Sessao.fromJson(await _post('/auth/registro', {
        'nome': nome,
        'username': username,
        'senha': senha,
      }));

  Future<Sessao> login({required String username, required String senha}) async =>
      Sessao.fromJson(await _post('/auth/login', {'username': username, 'senha': senha}));

  Future<void> logout() => _post('/auth/logout', null);

  Future<Usuario> me() async => Usuario.fromJson(await _get('/me'));

  Future<Usuario> atualizarNome(String nome) async =>
      Usuario.fromJson(await _patch('/me', {'nome': nome}));

  // ── Catálogo
  Future<PaginaPlantas> listarPlantas({String busca = '', int pagina = 1, int limite = 20}) async =>
      PaginaPlantas.fromJson(await _get('/plantas', query: {
        if (busca.trim().isNotEmpty) 'busca': busca.trim(),
        'pagina': pagina,
        'limite': limite,
      }));

  Future<Planta> obterPlanta(int id) async => Planta.fromJson(await _get('/plantas/$id'));

  Future<Planta> criarPlanta(Map<String, dynamic> dados) async =>
      Planta.fromJson(await _post('/plantas', dados));

  Future<Planta> atualizarPlanta(int id, Map<String, dynamic> dados) async =>
      Planta.fromJson(await _put('/plantas/$id', dados));

  Future<void> excluirPlanta(int id) => _delete('/plantas/$id');

  Future<void> enviarImagem(int id, Uint8List bytes) =>
      _put('/plantas/$id/imagem', {'imagemBase64': base64Encode(bytes)});

  Future<void> removerImagem(int id) => _delete('/plantas/$id/imagem');

  // ── Identificação
  Future<Identificacao> identificar(Uint8List bytes, {String organ = 'auto'}) async =>
      Identificacao.fromJson(await _post('/identificar', {
        'imagemBase64': base64Encode(bytes),
        'organ': organ,
      }));

  // ── Clima
  Future<Clima> clima(double lat, double lon) async =>
      Clima.fromJson(await _get('/clima', query: {'lat': lat, 'lon': lon}));

  // ── Minhas plantas
  Future<List<MinhaPlanta>> minhasPlantas() async {
    final j = await _get('/minhas-plantas');
    final lista = j['plantas'] is List ? j['plantas'] as List : const [];
    return lista.map((e) => MinhaPlanta.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<MinhaPlanta> adicionarMinhaPlanta(int plantaId, String apelido) async =>
      MinhaPlanta.fromJson(await _post('/minhas-plantas', {'plantaId': plantaId, 'apelido': apelido}));

  Future<void> removerMinhaPlanta(int id) => _delete('/minhas-plantas/$id');

  // ── Dispositivos e leituras
  Future<List<Dispositivo>> dispositivos() async {
    final j = await _get('/dispositivos');
    final lista = j['dispositivos'] is List ? j['dispositivos'] as List : const [];
    return lista.map((e) => Dispositivo.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<Dispositivo> criarDispositivo(String identificador, {String? nome}) async =>
      Dispositivo.fromJson(await _post('/dispositivos', {
        'identificador': identificador,
        if (nome != null && nome.trim().isNotEmpty) 'nome': nome.trim(),
      }));

  Future<void> removerDispositivo(int id) => _delete('/dispositivos/$id');

  Future<Leitura> enviarLeitura(
    int dispositivoId, {
    double? temperatura,
    double? umidadeAr,
    double? umidadeSolo,
    int? plantaId,
    DateTime? medidoEm,
  }) async =>
      Leitura.fromJson(await _post('/dispositivos/$dispositivoId/leituras', {
        if (temperatura != null) 'temperatura': temperatura,
        if (umidadeAr != null) 'umidadeAr': umidadeAr,
        if (umidadeSolo != null) 'umidadeSolo': umidadeSolo,
        if (plantaId != null) 'plantaId': plantaId,
        if (medidoEm != null) 'medidoEm': medidoEm.toUtc().toIso8601String(),
      }));

  Future<List<Leitura>> leituras(int plantaId, {DateTime? de, DateTime? ate, int limite = 50}) async {
    final j = await _get('/plantas/$plantaId/leituras', query: {
      if (de != null) 'de': de.toUtc().toIso8601String(),
      if (ate != null) 'ate': ate.toUtc().toIso8601String(),
      'limite': limite,
    });
    final lista = j['leituras'] is List ? j['leituras'] as List : const [];
    return lista.map((e) => Leitura.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<Recomendacao> recomendacao(int plantaId, {double? lat, double? lon}) async =>
      Recomendacao.fromJson(await _get('/plantas/$plantaId/recomendacao', query: {
        if (lat != null && lon != null) 'lat': lat,
        if (lat != null && lon != null) 'lon': lon,
      }));
}
