import '../core/config.dart';

double? _num(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

int? _int(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

DateTime? _data(dynamic v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;

String? _str(dynamic v) {
  if (v == null) return null;
  final s = v.toString();
  return s.isEmpty ? null : s;
}

Map<String, dynamic> _mapa(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<dynamic> _lista(dynamic v) => v is List ? v : const [];

// ───────────────────────── Usuário / sessão ─────────────────────────

class Usuario {
  const Usuario({required this.id, required this.nome, required this.username});

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
        id: _int(j['id']) ?? 0,
        nome: _str(j['nome']) ?? '',
        username: _str(j['username']) ?? '',
      );

  final int id;
  final String nome;
  final String username;

  String get primeiroNome => nome.trim().split(RegExp(r'\s+')).first;

  String get iniciais {
    final partes = nome.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes.first[0] + partes.last[0]).toUpperCase();
  }

  Map<String, dynamic> toJson() => {'id': id, 'nome': nome, 'username': username};
}

class Sessao {
  const Sessao({required this.token, required this.expiraEm, required this.usuario});

  factory Sessao.fromJson(Map<String, dynamic> j) => Sessao(
        token: _str(j['token']) ?? '',
        expiraEm: _data(j['expiraEm']),
        usuario: Usuario.fromJson(_mapa(j['usuario'])),
      );

  final String token;
  final DateTime? expiraEm;
  final Usuario usuario;
}

// ───────────────────────── Catálogo ─────────────────────────

class Cuidado {
  const Cuidado({required this.tipo, required this.descricao});

  factory Cuidado.fromJson(Map<String, dynamic> j) =>
      Cuidado(tipo: _str(j['tipo']) ?? '', descricao: _str(j['descricao']) ?? '');

  final String tipo;
  final String descricao;

  Map<String, dynamic> toJson() => {'tipo': tipo, 'descricao': descricao};
}

/// Planta do catálogo. Serve para o resumo (lista) e para a ficha completa.
class Planta {
  const Planta({
    required this.id,
    required this.nomePopular,
    required this.nomeCientifico,
    this.perfilClimatico,
    this.estacaoPreferida,
    this.umidadeSoloMin,
    this.umidadeSoloMax,
    this.fonte,
    this.descricao,
    this.diasGerminacao,
    this.diasFloracao,
    this.diasAmadurecimento,
    this.regioes = const [],
    this.cuidados = const [],
    this.temImagem,
    this.completa = false,
  });

  factory Planta.fromJson(Map<String, dynamic> j) => Planta(
        id: _int(j['id']) ?? 0,
        nomePopular: _str(j['nomePopular']) ?? '',
        nomeCientifico: _str(j['nomeCientifico']) ?? '',
        perfilClimatico: _str(j['perfilClimatico']),
        estacaoPreferida: _str(j['estacaoPreferida']),
        umidadeSoloMin: _num(j['umidadeSoloMin']),
        umidadeSoloMax: _num(j['umidadeSoloMax']),
        fonte: _str(j['fonte']),
        descricao: _str(j['descricao']),
        diasGerminacao: _int(j['diasGerminacao']),
        diasFloracao: _int(j['diasFloracao']),
        diasAmadurecimento: _int(j['diasAmadurecimento']),
        regioes: _lista(j['regioes']).map((e) => e.toString()).toList(),
        cuidados: _lista(j['cuidados']).map((e) => Cuidado.fromJson(_mapa(e))).toList(),
        temImagem: j['temImagem'] is bool ? j['temImagem'] as bool : null,
        completa: j.containsKey('regioes') || j.containsKey('cuidados') || j['completa'] == true,
      );

  final int id;
  final String nomePopular;
  final String nomeCientifico;
  final String? perfilClimatico;
  final String? estacaoPreferida;
  final double? umidadeSoloMin;
  final double? umidadeSoloMax;
  final String? fonte;
  final String? descricao;
  final int? diasGerminacao;
  final int? diasFloracao;
  final int? diasAmadurecimento;
  final List<String> regioes;
  final List<Cuidado> cuidados;

  /// `null` = desconhecido (resumo não informa); tenta carregar a imagem mesmo assim.
  final bool? temImagem;
  final bool completa;

  bool get temFaixaUmidade => umidadeSoloMin != null && umidadeSoloMax != null;
  bool get temCiclo =>
      diasGerminacao != null || diasFloracao != null || diasAmadurecimento != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nomePopular': nomePopular,
        'nomeCientifico': nomeCientifico,
        'perfilClimatico': perfilClimatico,
        'estacaoPreferida': estacaoPreferida,
        'umidadeSoloMin': umidadeSoloMin,
        'umidadeSoloMax': umidadeSoloMax,
        'fonte': fonte,
        'descricao': descricao,
        'diasGerminacao': diasGerminacao,
        'diasFloracao': diasFloracao,
        'diasAmadurecimento': diasAmadurecimento,
        if (completa) 'regioes': regioes,
        if (completa) 'cuidados': cuidados.map((c) => c.toJson()).toList(),
        if (temImagem != null) 'temImagem': temImagem,
        'completa': completa,
      };
}

class PaginaPlantas {
  const PaginaPlantas({
    required this.plantas,
    required this.total,
    required this.pagina,
    required this.limite,
    this.offline = false,
  });

  factory PaginaPlantas.fromJson(Map<String, dynamic> j) => PaginaPlantas(
        plantas: _lista(j['plantas']).map((e) => Planta.fromJson(_mapa(e))).toList(),
        total: _int(j['total']) ?? 0,
        pagina: _int(j['pagina']) ?? 1,
        limite: _int(j['limite']) ?? 20,
      );

  final List<Planta> plantas;
  final int total;
  final int pagina;
  final int limite;
  final bool offline;
}

// ───────────────────────── Identificação ─────────────────────────

class Candidato {
  const Candidato({
    required this.nomeCientifico,
    required this.nomesPopulares,
    required this.confianca,
    this.familia,
    this.genero,
    this.plantaId,
    this.nomePopularCatalogo,
  });

  factory Candidato.fromJson(Map<String, dynamic> j) => Candidato(
        nomeCientifico: _str(j['nomeCientifico']) ?? '',
        nomesPopulares: _lista(j['nomesPopulares']).map((e) => e.toString()).toList(),
        confianca: (_num(j['confianca']) ?? 0).clamp(0, 1).toDouble(),
        familia: _str(j['familia']),
        genero: _str(j['genero']),
        plantaId: _int(j['plantaId']),
        nomePopularCatalogo: _str(j['nomePopularCatalogo']),
      );

  final String nomeCientifico;
  final List<String> nomesPopulares;
  final double confianca;
  final String? familia;
  final String? genero;
  final int? plantaId;
  final String? nomePopularCatalogo;

  bool get noCatalogo => plantaId != null;

  String get titulo {
    if (nomePopularCatalogo != null) return nomePopularCatalogo!;
    if (nomesPopulares.isNotEmpty) {
      final n = nomesPopulares.first;
      return n.isEmpty ? nomeCientifico : n[0].toUpperCase() + n.substring(1);
    }
    return nomeCientifico;
  }
}

class Identificacao {
  const Identificacao({
    required this.provedor,
    required this.cache,
    required this.candidatos,
    this.aviso,
  });

  factory Identificacao.fromJson(Map<String, dynamic> j) => Identificacao(
        provedor: _str(j['provedor']) ?? '',
        cache: j['cache'] == true,
        aviso: _str(j['aviso']),
        candidatos: _lista(j['candidatos']).map((e) => Candidato.fromJson(_mapa(e))).toList(),
      );

  final String provedor;
  final bool cache;
  final String? aviso;
  final List<Candidato> candidatos;
}

// ───────────────────────── Clima ─────────────────────────

class ClimaAtual {
  const ClimaAtual({
    this.temperatura,
    this.sensacaoTermica,
    this.umidade,
    this.descricao,
    this.icone,
    this.ventoMs,
    this.chuvaMm1h,
  });

  factory ClimaAtual.fromJson(Map<String, dynamic> j) => ClimaAtual(
        temperatura: _num(j['temperatura']),
        sensacaoTermica: _num(j['sensacaoTermica']),
        umidade: _num(j['umidade']),
        descricao: _str(j['descricao']),
        icone: _str(j['icone']),
        ventoMs: _num(j['ventoMs']),
        chuvaMm1h: _num(j['chuvaMm1h']),
      );

  final double? temperatura;
  final double? sensacaoTermica;
  final double? umidade;
  final String? descricao;
  final String? icone;
  final double? ventoMs;
  final double? chuvaMm1h;
}

class Previsao {
  const Previsao({
    required this.em,
    this.temperatura,
    this.probabilidadeChuva,
    this.descricao,
    this.icone,
  });

  factory Previsao.fromJson(Map<String, dynamic> j) => Previsao(
        em: _data(j['em']) ?? DateTime.now(),
        temperatura: _num(j['temperatura']),
        probabilidadeChuva: _num(j['probabilidadeChuva']),
        descricao: _str(j['descricao']),
        icone: _str(j['icone']),
      );

  final DateTime em;
  final double? temperatura;
  final double? probabilidadeChuva;
  final String? descricao;
  final String? icone;
}

class Clima {
  const Clima({
    required this.atual,
    required this.proximas,
    this.nomeLocal,
    this.pais,
    this.probabilidadeChuvaMax24h,
    this.cache = false,
  });

  factory Clima.fromJson(Map<String, dynamic> j) {
    final local = _mapa(j['local']);
    return Clima(
      nomeLocal: _str(local['nome']),
      pais: _str(local['pais']),
      atual: ClimaAtual.fromJson(_mapa(j['atual'])),
      proximas: _lista(j['proximas']).map((e) => Previsao.fromJson(_mapa(e))).toList(),
      probabilidadeChuvaMax24h: _num(j['probabilidadeChuvaMax24h']),
      cache: j['cache'] == true,
    );
  }

  final String? nomeLocal;
  final String? pais;
  final ClimaAtual atual;
  final List<Previsao> proximas;
  final double? probabilidadeChuvaMax24h;
  final bool cache;
}

// ───────────────────────── Usuário: plantas, sensores ─────────────────────────

class MinhaPlanta {
  const MinhaPlanta({
    required this.id,
    required this.apelido,
    required this.planta,
    this.criadoEm,
  });

  factory MinhaPlanta.fromJson(Map<String, dynamic> j) => MinhaPlanta(
        id: _int(j['id']) ?? 0,
        apelido: _str(j['apelido']) ?? '',
        criadoEm: _data(j['criadoEm']),
        planta: Planta.fromJson(_mapa(j['planta'])),
      );

  final int id;
  final String apelido;
  final DateTime? criadoEm;
  final Planta planta;
}

class Dispositivo {
  const Dispositivo({
    required this.id,
    required this.identificador,
    this.nome,
    this.ultimaComunicacaoEm,
    this.criadoEm,
  });

  factory Dispositivo.fromJson(Map<String, dynamic> j) => Dispositivo(
        id: _int(j['id']) ?? 0,
        identificador: _str(j['identificador']) ?? '',
        nome: _str(j['nome']),
        ultimaComunicacaoEm: _data(j['ultimaComunicacaoEm']),
        criadoEm: _data(j['criadoEm']),
      );

  final int id;
  final String identificador;
  final String? nome;
  final DateTime? ultimaComunicacaoEm;
  final DateTime? criadoEm;

  String get nomeExibicao => nome ?? identificador;

  bool get online =>
      ultimaComunicacaoEm != null &&
      DateTime.now().difference(ultimaComunicacaoEm!) <= AppConfig.janelaOnline;
}

class Leitura {
  const Leitura({
    required this.id,
    required this.medidoEm,
    this.dispositivoId,
    this.plantaId,
    this.temperatura,
    this.umidadeAr,
    this.umidadeSolo,
  });

  factory Leitura.fromJson(Map<String, dynamic> j) => Leitura(
        id: _int(j['id']) ?? 0,
        dispositivoId: _int(j['dispositivoId']),
        plantaId: _int(j['plantaId']),
        temperatura: _num(j['temperatura']),
        umidadeAr: _num(j['umidadeAr']),
        umidadeSolo: _num(j['umidadeSolo']),
        medidoEm: _data(j['medidoEm']) ?? DateTime.now(),
      );

  final int id;
  final int? dispositivoId;
  final int? plantaId;
  final double? temperatura;
  final double? umidadeAr;
  final double? umidadeSolo;
  final DateTime medidoEm;
}

enum AcaoRega { regar, manter, esperar, semDados }

AcaoRega acaoDe(String? codigo) {
  switch (codigo) {
    case 'REGAR':
      return AcaoRega.regar;
    case 'MANTER':
      return AcaoRega.manter;
    case 'ESPERAR':
      return AcaoRega.esperar;
    default:
      return AcaoRega.semDados;
  }
}

class Recomendacao {
  const Recomendacao({
    required this.planta,
    required this.acao,
    required this.motivos,
    this.umidadeSoloAtual,
    this.faixaMin,
    this.faixaMax,
    this.ultimaLeituraEm,
    this.probabilidadeChuvaMax24h,
    this.temperaturaClima,
    this.avisoClima,
  });

  factory Recomendacao.fromJson(Map<String, dynamic> j) {
    final faixa = _mapa(j['faixaIdeal']);
    final clima = _mapa(j['clima']);
    final atual = _mapa(clima['atual']);
    return Recomendacao(
      planta: Planta.fromJson(_mapa(j['planta'])),
      acao: acaoDe(_str(j['acao'])),
      motivos: _lista(j['motivos']).map((e) => e.toString()).toList(),
      umidadeSoloAtual: _num(j['umidadeSoloAtual']),
      faixaMin: _num(faixa['min']),
      faixaMax: _num(faixa['max']),
      ultimaLeituraEm: _data(j['ultimaLeituraEm']),
      probabilidadeChuvaMax24h:
          _num(j['probabilidadeChuvaMax24h']) ?? _num(clima['probabilidadeChuvaMax24h']),
      temperaturaClima: _num(atual['temperatura']),
      avisoClima: _str(j['avisoClima']),
    );
  }

  final Planta planta;
  final AcaoRega acao;
  final List<String> motivos;
  final double? umidadeSoloAtual;
  final double? faixaMin;
  final double? faixaMax;
  final DateTime? ultimaLeituraEm;
  final double? probabilidadeChuvaMax24h;
  final double? temperaturaClima;
  final String? avisoClima;
}

class StatusApi {
  const StatusApi({required this.ok, required this.bancoDisponivel, this.horario});

  factory StatusApi.fromJson(Map<String, dynamic> j) => StatusApi(
        ok: j['status'] == 'ok',
        bancoDisponivel: j['db'] == 'available',
        horario: _data(j['timestamp']),
      );

  final bool ok;
  final bool bancoDisponivel;
  final DateTime? horario;
}
