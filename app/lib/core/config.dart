class AppConfig {
  AppConfig._();

  /// Defina em build: flutter run --dart-define=API_BASE_URL=http://host:3001/api/v1
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://152.67.34.79:3001/api/v1',
  );

  /// Coordenadas usadas quando a localização do aparelho não está disponível
  /// (Belo Horizonte, mesmo exemplo do contrato da API).
  static const latPadrao = -19.92;
  static const lonPadrao = -43.94;

  /// Dispositivo considerado "online" se comunicou nesse intervalo.
  static const janelaOnline = Duration(minutes: 15);
}
