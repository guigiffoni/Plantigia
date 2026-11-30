# Integração com o app Flutter

A API não depende do app existir: o contrato (`docs/api-contract.md` e
`docs/openapi.yaml`) é a fonte de verdade. Abaixo, o caminho mais curto para o
time de desenvolvimento móvel consumir a API.

## 1. Base URL

Defina em tempo de build (mesmo padrão já usado no PlaceZ):

```bash
flutter run --dart-define=API_BASE_URL=http://152.67.34.79:3001/api/v1
```

No Android 11+, HTTP simples exige liberar tráfego não seguro enquanto for
demonstração (`android/app/src/main/AndroidManifest.xml`):

```xml
<application android:usesCleartextTraffic="true" ...>
```

Para produção, o correto é HTTPS (domínio + proxy reverso na VPS).

## 2. Cliente HTTP com token

Use `dio` e `flutter_secure_storage`:

```dart
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiClient {
  ApiClient() {
    _dio = Dio(BaseOptions(
      baseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://152.67.34.79:3001/api/v1',
      ),
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'token');
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
    ));
  }

  late final Dio _dio;
  final _storage = const FlutterSecureStorage();

  /// Traduz o envelope { error: { code, message, details } } em exceção.
  ApiException erroDe(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] is Map) {
      final erro = data['error'] as Map;
      return ApiException(
        code: erro['code'] as String? ?? 'ERRO',
        message: erro['message'] as String? ?? 'Falha inesperada.',
        status: e.response?.statusCode ?? 0,
      );
    }
    return ApiException(code: 'REDE', message: e.message ?? 'Falha de rede.', status: 0);
  }

  Future<void> salvarToken(String token) => _storage.write(key: 'token', value: token);
  Future<void> limparToken() => _storage.delete(key: 'token');
  Dio get dio => _dio;
}

class ApiException implements Exception {
  ApiException({required this.code, required this.message, required this.status});
  final String code;
  final String message;
  final int status;
  @override
  String toString() => '$code ($status): $message';
}
```

## 3. Autenticação

```dart
Future<Map<String, dynamic>> registrar(
  ApiClient api, String nome, String username, String senha,
) async {
  try {
    final r = await api.dio.post('/auth/registro', data: {
      'nome': nome, 'username': username, 'senha': senha,
    });
    await api.salvarToken(r.data['token'] as String);
    return r.data['usuario'] as Map<String, dynamic>;
  } on DioException catch (e) {
    throw api.erroDe(e);
  }
}

Future<Map<String, dynamic>> login(
  ApiClient api, String username, String senha,
) async {
  try {
    final r = await api.dio.post('/auth/login', data: {
      'username': username, 'senha': senha,
    });
    await api.salvarToken(r.data['token'] as String);
    return r.data['usuario'] as Map<String, dynamic>;
  } on DioException catch (e) {
    throw api.erroDe(e);
  }
}
```

O token dura 30 dias. Em `401 SESSAO_EXPIRADA`, limpe o token e volte ao login.

## 4. Catálogo

```dart
Future<List<dynamic>> buscarPlantas(ApiClient api, String busca, {int pagina = 1}) async {
  final r = await api.dio.get('/plantas', queryParameters: {
    'busca': busca, 'pagina': pagina, 'limite': 20,
  });
  return r.data['plantas'] as List<dynamic>;
}

Future<Map<String, dynamic>> detalhePlanta(ApiClient api, int id) async {
  final r = await api.dio.get('/plantas/$id');
  return r.data as Map<String, dynamic>;
}

String urlImagem(ApiClient api, int id) => '${api.dio.options.baseUrl}/plantas/$id/imagem';
```

A busca ignora acento e caixa (`hortela` encontra `Hortelã`).

## 5. Identificação por imagem

Envie a imagem em base64 (JPEG ou PNG até 5 MB):

```dart
Future<List<dynamic>> identificar(ApiClient api, Uint8List bytes) async {
  try {
    final r = await api.dio.post('/identificar', data: {
      'imagemBase64': base64Encode(bytes),
      'organ': 'auto', // ou leaf/flower/fruit/bark
    });
    return r.data['candidatos'] as List<dynamic>;
  } on DioException catch (e) {
    throw api.erroDe(e);
  }
}
```

Cada candidato traz `nomeCientifico`, `confianca` (0–1) e `plantaId` quando a
espécie já está no catálogo — use `plantaId` para navegar direto para a ficha.
A mesma imagem repetida vem do cache (`cache: true`) e não consome cota.

## 6. Clima

```dart
Future<Map<String, dynamic>> clima(ApiClient api, double lat, double lon) async {
  final r = await api.dio.get('/clima', queryParameters: {'lat': lat, 'lon': lon});
  return r.data as Map<String, dynamic>;
}
```

## 7. Minhas plantas, sensores e recomendação

```dart
// lista pessoal
final minhas = (await api.dio.get('/minhas-plantas')).data['plantas'] as List;

// adicionar
await api.dio.post('/minhas-plantas', data: {'plantaId': 1, 'apelido': 'Janela'});

// dispositivo ESP32
final dev = await api.dio.post('/dispositivos', data: {'identificador': 'ESP32-01'});

// leitura manual (o ESP32 normalmente publica via MQTT)
await api.dio.post('/dispositivos/${dev.data['id']}/leituras', data: {
  'temperatura': 24.5, 'umidadeAr': 63, 'umidadeSolo': 35, 'plantaId': 1,
});

// histórico
final historico = (await api.dio.get('/plantas/1/leituras',
  queryParameters: {'limite': 50})).data['leituras'] as List;

// recomendação (clima opcional via lat/lon)
final rec = (await api.dio.get('/plantas/1/recomendacao',
  queryParameters: {'lat': -19.92, 'lon': -43.94})).data;
// rec['acao'] -> REGAR | MANTER | ESPERAR | SEM_DADOS
```

## 8. Tratamento de erros no app

| HTTP | Código | Ação no app |
|---|---|---|
| 400 | `VALIDACAO` | mostrar `details[].mensagem` por campo |
| 401 | `NAO_AUTENTICADO` / `SESSAO_EXPIRADA` | limpar token e ir ao login |
| 404 | `*_NAO_ENCONTRADA` | tela de "não encontrado" |
| 409 | `USERNAME_EM_USO`, `APELIDO_EM_USO`, `DISPOSITIVO_EM_USO` | mensagem inline |
| 429 | `LIMITE_PROVEDOR` | avisar "tente mais tarde" |
| 503 | `BANCO_INDISPONIVEL`, `PROVEDOR_INDISPONIVEL` | modo offline (SQLite) |

## 9. Alternativa: gerar cliente Dart do OpenAPI

Se preferirem código gerado, use o `docs/openapi.yaml` com o
`openapi-generator`:

```bash
npx @openapitools/openapi-generator-cli generate \
  -i docs/openapi.yaml -g dart-dio -o ../app/lib/api
```

O contrato em Markdown (`api-contract.md`) continua sendo o material de
referência para revisão humana.

## 10. O que o app deve manter offline

Já previsto na declaração de escopo: catálogo consultado fica em SQLite, então
busca e fichas funcionam sem rede. Identificação por imagem, clima, leituras
novas e recomendação exigem a API.
