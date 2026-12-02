import 'package:intl/intl.dart';

const _comAcento = 'áàâãä' 'éèêë' 'íìîï' 'óòôõö' 'úùûü' 'çñ';
const _semAcento = 'aaaaa' 'eeee' 'iiii' 'ooooo' 'uuuu' 'cn';

/// Minúsculas e sem acento — mesma regra de busca da API.
String normalizar(String texto) {
  final buffer = StringBuffer();
  for (final ch in texto.toLowerCase().split('')) {
    final i = _comAcento.indexOf(ch);
    buffer.write(i >= 0 ? _semAcento[i] : ch);
  }
  return buffer.toString();
}

String dataHora(DateTime d) => DateFormat('dd/MM/yyyy HH:mm', 'pt_BR').format(d);
String dataCurta(DateTime d) => DateFormat('dd/MM', 'pt_BR').format(d);
String dataLonga(DateTime d) => DateFormat("d 'de' MMMM 'de' y", 'pt_BR').format(d);
String hora(DateTime d) => DateFormat('HH:mm', 'pt_BR').format(d);
String diaHora(DateTime d) => DateFormat('dd/MM HH:mm', 'pt_BR').format(d);

String relativo(DateTime d) {
  final dif = DateTime.now().difference(d);
  if (dif.isNegative || dif.inMinutes < 1) return 'agora';
  if (dif.inMinutes < 60) return 'há ${dif.inMinutes} min';
  if (dif.inHours < 24) return 'há ${dif.inHours} h';
  if (dif.inDays < 7) return dif.inDays == 1 ? 'ontem' : 'há ${dif.inDays} dias';
  return dataCurta(d);
}

String numero(num valor, {int casas = 1}) {
  final f = NumberFormat.decimalPatternDigits(locale: 'pt_BR', decimalDigits: casas);
  return f.format(valor);
}

String percentual(double fracao) => '${(fracao * 100).round()}%';

String capitalizar(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
