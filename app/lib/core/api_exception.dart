class CampoErro {
  const CampoErro(this.campo, this.mensagem);
  final String campo;
  final String mensagem;
}

/// Envelope `{ error: { code, message, details } }` da API.
class ApiException implements Exception {
  ApiException({
    required this.code,
    required this.message,
    required this.status,
    this.details = const [],
  });

  final String code;
  final String message;
  final int status;
  final List<CampoErro> details;

  bool get semRede => status == 0;
  bool get sessaoInvalida => code == 'NAO_AUTENTICADO' || code == 'SESSAO_EXPIRADA';

  /// Situações em que o app cai para o cache local (SQLite).
  bool get offline => semRede || code == 'BANCO_INDISPONIVEL';

  bool get naoEncontrado => status == 404;

  String? erroDoCampo(String campo) {
    for (final d in details) {
      if (d.campo == campo) return d.mensagem;
    }
    return null;
  }

  Map<String, String> get errosPorCampo => {for (final d in details) d.campo: d.mensagem};

  String get mensagemAmigavel {
    switch (code) {
      case 'REDE':
        return 'Sem conexão com o servidor. Verifique sua internet.';
      case 'BANCO_INDISPONIVEL':
        return 'O servidor está sem banco de dados no momento.';
      case 'PROVEDOR_INDISPONIVEL':
        return 'Serviço externo indisponível no momento. Tente mais tarde.';
      case 'LIMITE_PROVEDOR':
        return 'Limite de consultas atingido. Tente novamente mais tarde.';
      case 'SESSAO_EXPIRADA':
        return 'Sua sessão expirou. Entre novamente.';
      case 'NAO_AUTENTICADO':
        return 'Você precisa entrar para continuar.';
      case 'SEM_PERMISSAO':
        return 'Somente curadores podem alterar o catálogo.';
      case 'ERRO_INTERNO':
        return 'Algo deu errado no servidor. Tente novamente.';
      case 'VALIDACAO':
        if (details.isNotEmpty) return details.map((d) => d.mensagem).join('\n');
        return message;
      default:
        return message.isNotEmpty ? message : 'Falha inesperada.';
    }
  }

  @override
  String toString() => '$code ($status): $message';
}

String mensagemDeErro(Object erro) {
  if (erro is ApiException) return erro.mensagemAmigavel;
  return 'Falha inesperada. Tente novamente.';
}
