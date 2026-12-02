import 'package:geolocator/geolocator.dart';

import '../core/config.dart';

class Coordenadas {
  const Coordenadas(this.lat, this.lon, {this.aproximada = false});
  final double lat;
  final double lon;

  /// true quando caiu no ponto padrão por falta de permissão/GPS.
  final bool aproximada;
}

class LocalizacaoService {
  Coordenadas? _cache;
  DateTime? _quando;
  Future<Coordenadas>? _pendente;

  Future<Coordenadas> obter({bool forcar = false}) async {
    final cache = _cache;
    if (!forcar &&
        cache != null &&
        _quando != null &&
        DateTime.now().difference(_quando!) < const Duration(minutes: 10)) {
      return cache;
    }
    final futuro = _pendente ??= _ler();
    final c = await futuro;
    _pendente = null;
    _cache = c;
    _quando = DateTime.now();
    return c;
  }

  Future<Coordenadas> _ler() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return _padrao();
      var permissao = await Geolocator.checkPermission();
      if (permissao == LocationPermission.denied) {
        permissao = await Geolocator.requestPermission();
      }
      if (permissao == LocationPermission.denied ||
          permissao == LocationPermission.deniedForever) {
        return _padrao();
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return Coordenadas(pos.latitude, pos.longitude);
    } catch (_) {
      try {
        final ultima = await Geolocator.getLastKnownPosition();
        if (ultima != null) return Coordenadas(ultima.latitude, ultima.longitude);
      } catch (_) {}
      return _padrao();
    }
  }

  Coordenadas _padrao() =>
      const Coordenadas(AppConfig.latPadrao, AppConfig.lonPadrao, aproximada: true);
}
