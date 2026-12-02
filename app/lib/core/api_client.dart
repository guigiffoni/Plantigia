import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api_exception.dart';
import 'config.dart';

/// Cliente HTTP com Bearer token, conforme docs/flutter-integration.md.
class ApiClient {
  ApiClient({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 60),
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = _token ?? await _storage.read(key: _chaveToken);
          _token = token;
          if (token != null) options.headers['Authorization'] = 'Bearer $token';
          handler.next(options);
        },
        onError: (e, handler) async {
          final codigo = _codigoDe(e);
          final rotaAuth = e.requestOptions.path.startsWith('/auth/');
          if (e.response?.statusCode == 401 &&
              (codigo == 'SESSAO_EXPIRADA' || codigo == 'NAO_AUTENTICADO') &&
              !rotaAuth &&
              _token != null) {
            await limparSessao();
            onSessaoExpirada?.call();
          }
          handler.next(e);
        },
      ),
    );
  }

  static const _chaveToken = 'token';
  static const _chaveUsuario = 'usuario';

  final FlutterSecureStorage _storage;
  late final Dio dio;
  String? _token;

  /// Chamado quando a API responde 401 SESSAO_EXPIRADA/NAO_AUTENTICADO.
  void Function()? onSessaoExpirada;

  String get baseUrl => dio.options.baseUrl;

  Future<String?> lerToken() async => _token ??= await _storage.read(key: _chaveToken);

  Future<void> salvarToken(String token) async {
    _token = token;
    await _storage.write(key: _chaveToken, value: token);
  }

  Future<void> salvarUsuario(Map<String, dynamic> usuario) =>
      _storage.write(key: _chaveUsuario, value: jsonEncode(usuario));

  Future<Map<String, dynamic>?> lerUsuario() async {
    final bruto = await _storage.read(key: _chaveUsuario);
    if (bruto == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(bruto) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> limparSessao() async {
    _token = null;
    await _storage.delete(key: _chaveToken);
    await _storage.delete(key: _chaveUsuario);
  }

  /// URL pública da imagem da planta. `versao` evita cache após troca de imagem.
  String urlImagem(int plantaId, {int versao = 0}) =>
      '$baseUrl/plantas/$plantaId/imagem${versao > 0 ? '?v=$versao' : ''}';

  /// Executa a chamada traduzindo DioException em ApiException.
  Future<T> executar<T>(Future<T> Function() chamada) async {
    try {
      return await chamada();
    } on DioException catch (e) {
      throw erroDe(e);
    }
  }

  ApiException erroDe(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] is Map) {
      final erro = data['error'] as Map;
      final detalhes = <CampoErro>[];
      final brutos = erro['details'];
      if (brutos is List) {
        for (final d in brutos) {
          if (d is Map) {
            detalhes.add(CampoErro(
              (d['campo'] ?? '').toString(),
              (d['mensagem'] ?? d['message'] ?? '').toString(),
            ));
          }
        }
      }
      return ApiException(
        code: erro['code'] as String? ?? 'ERRO',
        message: erro['message'] as String? ?? 'Falha inesperada.',
        status: e.response?.statusCode ?? 0,
        details: detalhes,
      );
    }
    if (e.response != null) {
      return ApiException(
        code: 'HTTP_${e.response!.statusCode}',
        message: 'Resposta inesperada do servidor (${e.response!.statusCode}).',
        status: e.response!.statusCode ?? 0,
      );
    }
    return ApiException(code: 'REDE', message: e.message ?? 'Falha de rede.', status: 0);
  }

  static String? _codigoDe(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] is Map) return (data['error'] as Map)['code'] as String?;
    return null;
  }
}
