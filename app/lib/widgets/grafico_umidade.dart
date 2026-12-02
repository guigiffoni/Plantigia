import 'package:flutter/material.dart';

import '../core/formato.dart';
import '../core/theme.dart';
import '../data/models.dart';

/// Linha da umidade do solo no tempo, com a faixa ideal da espécie em destaque.
class GraficoUmidade extends StatelessWidget {
  const GraficoUmidade({
    super.key,
    required this.leituras,
    this.faixaMin,
    this.faixaMax,
    this.altura = 190,
  });

  final List<Leitura> leituras;
  final double? faixaMin;
  final double? faixaMax;
  final double altura;

  @override
  Widget build(BuildContext context) {
    final pontos = leituras.where((l) => l.umidadeSolo != null).toList()
      ..sort((a, b) => a.medidoEm.compareTo(b.medidoEm));
    if (pontos.length < 2) {
      return SizedBox(
        height: 120,
        child: Center(
          child: Text(
            pontos.isEmpty
                ? 'Nenhuma leitura de umidade do solo neste período.'
                : 'Uma leitura só — o gráfico aparece a partir de duas.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Cores.textoSec),
          ),
        ),
      );
    }
    return SizedBox(
      height: altura,
      width: double.infinity,
      child: CustomPaint(painter: _Pintor(pontos, faixaMin, faixaMax)),
    );
  }
}

class _Pintor extends CustomPainter {
  _Pintor(this.pontos, this.faixaMin, this.faixaMax);

  final List<Leitura> pontos;
  final double? faixaMin;
  final double? faixaMax;

  @override
  void paint(Canvas canvas, Size size) {
    const esquerda = 36.0;
    const direita = 10.0;
    const topo = 8.0;
    const base = 24.0;
    final area = Rect.fromLTRB(esquerda, topo, size.width - direita, size.height - base);

    double y(double v) => area.bottom - (v.clamp(0, 100) / 100) * area.height;

    final t0 = pontos.first.medidoEm.millisecondsSinceEpoch.toDouble();
    final t1 = pontos.last.medidoEm.millisecondsSinceEpoch.toDouble();
    final intervalo = (t1 - t0) <= 0 ? 1.0 : (t1 - t0);
    double x(DateTime d) => area.left + ((d.millisecondsSinceEpoch - t0) / intervalo) * area.width;

    // Faixa ideal
    final min = faixaMin;
    final max = faixaMax;
    if (min != null && max != null) {
      canvas.drawRect(
        Rect.fromLTRB(area.left, y(max), area.right, y(min)),
        Paint()..color = Cores.painel,
      );
    }

    // Grade + rótulos do eixo Y
    final grade = Paint()
      ..color = Cores.borda
      ..strokeWidth = 1;
    for (final v in const [0, 25, 50, 75, 100]) {
      final yy = y(v.toDouble());
      canvas.drawLine(Offset(area.left, yy), Offset(area.right, yy), grade);
      _texto(canvas, '$v%', Offset(0, yy - 7), largura: esquerda - 6, alinhamento: TextAlign.right);
    }

    // Linha e preenchimento
    final linha = Path();
    for (var i = 0; i < pontos.length; i++) {
      final p = Offset(x(pontos[i].medidoEm), y(pontos[i].umidadeSolo!));
      if (i == 0) {
        linha.moveTo(p.dx, p.dy);
      } else {
        linha.lineTo(p.dx, p.dy);
      }
    }
    final preenchimento = Path.from(linha)
      ..lineTo(x(pontos.last.medidoEm), area.bottom)
      ..lineTo(x(pontos.first.medidoEm), area.bottom)
      ..close();
    canvas.drawPath(preenchimento, Paint()..color = Cores.verdeSuave);
    canvas.drawPath(
      linha,
      Paint()
        ..color = Cores.verde
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // Último ponto
    final ultimo = Offset(x(pontos.last.medidoEm), y(pontos.last.umidadeSolo!));
    canvas.drawCircle(ultimo, 6, Paint()..color = Colors.white);
    canvas.drawCircle(
      ultimo,
      6,
      Paint()
        ..color = Cores.floresta
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Rótulos do eixo X
    final yRotulo = area.bottom + 6;
    _texto(canvas, diaHora(pontos.first.medidoEm), Offset(area.left, yRotulo), largura: 90);
    _texto(
      canvas,
      diaHora(pontos.last.medidoEm),
      Offset(area.right - 90, yRotulo),
      largura: 90,
      alinhamento: TextAlign.right,
    );
  }

  void _texto(
    Canvas canvas,
    String texto,
    Offset origem, {
    double largura = 80,
    TextAlign alinhamento = TextAlign.left,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: texto,
        style: const TextStyle(fontSize: 10, color: Cores.textoSec),
      ),
      textAlign: alinhamento,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: largura, maxWidth: largura);
    tp.paint(canvas, origem);
  }

  @override
  bool shouldRepaint(covariant _Pintor old) =>
      old.pontos != pontos || old.faixaMin != faixaMin || old.faixaMax != faixaMax;
}
