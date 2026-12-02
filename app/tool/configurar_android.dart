// Ajusta o projeto Android gerado pelo `flutter create` para o Plantigia.
// Uso (dentro da pasta app/):  dart run tool/configurar_android.dart
import 'dart:io';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (!manifest.existsSync()) {
    stderr.writeln('AndroidManifest.xml não encontrado. '
        'Rode antes: flutter create . --platforms=android --org br.plantigia');
    exit(1);
  }

  var xml = manifest.readAsStringSync();
  const permissoes = [
    'android.permission.INTERNET',
    'android.permission.ACCESS_COARSE_LOCATION',
    'android.permission.ACCESS_FINE_LOCATION',
  ];
  for (final p in permissoes) {
    if (!xml.contains(p)) {
      xml = xml.replaceFirst(
        '<application',
        '<uses-permission android:name="$p"/>\n    <application',
      );
    }
  }
  if (!xml.contains('usesCleartextTraffic')) {
    xml = xml.replaceFirst(
      '<application',
      '<application\n        android:usesCleartextTraffic="true"',
    );
  }
  xml = xml.replaceFirst('android:label="plantigia"', 'android:label="Plantigia"');
  manifest.writeAsStringSync(xml);
  stdout.writeln('✔ AndroidManifest.xml: permissões, HTTP de demonstração e nome do app.');

  for (final caminho in ['android/app/build.gradle.kts', 'android/app/build.gradle']) {
    final gradle = File(caminho);
    if (!gradle.existsSync()) continue;
    final texto = gradle.readAsStringSync();
    if (texto.contains('flutter.minSdkVersion')) {
      gradle.writeAsStringSync(texto.replaceAll('flutter.minSdkVersion', '30'));
      stdout.writeln('✔ $caminho: minSdk = 30 (Android 11+).');
    }
  }
}
