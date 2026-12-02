import 'package:flutter_test/flutter_test.dart';
import 'package:plantigia/core/formato.dart';
import 'package:plantigia/data/models.dart';

void main() {
  test('normalizar ignora acento e caixa, como a API', () {
    expect(normalizar('Manjericão'), 'manjericao');
    expect(normalizar('HORTELÃ'), 'hortela');
  });

  test('Recomendacao lê o contrato da API', () {
    final r = Recomendacao.fromJson({
      'planta': {'id': 1, 'nomePopular': 'Manjericão', 'nomeCientifico': 'Ocimum basilicum'},
      'acao': 'REGAR',
      'motivos': ['Umidade do solo em 25%, abaixo do mínimo ideal (40%).'],
      'umidadeSoloAtual': 25,
      'faixaIdeal': {'min': 40, 'max': 60},
      'ultimaLeituraEm': '2026-11-30T00:05:00.000Z',
      'probabilidadeChuvaMax24h': 0.2,
      'clima': {
        'atual': {'temperatura': 24.3},
        'probabilidadeChuvaMax24h': 0.2,
        'cache': false,
      },
      'avisoClima': null,
    });
    expect(r.acao, AcaoRega.regar);
    expect(r.faixaMin, 40);
    expect(r.temperaturaClima, 24.3);
  });

  test('Planta distingue resumo de ficha completa', () {
    final resumo = Planta.fromJson({'id': 1, 'nomePopular': 'A', 'nomeCientifico': 'B'});
    final ficha = Planta.fromJson({
      'id': 1,
      'nomePopular': 'A',
      'nomeCientifico': 'B',
      'regioes': ['Sudeste'],
      'cuidados': [
        {'tipo': 'Rega', 'descricao': 'Regar 2 a 3 vezes por semana.'},
      ],
      'temImagem': true,
    });
    expect(resumo.completa, isFalse);
    expect(ficha.completa, isTrue);
    expect(Planta.fromJson(ficha.toJson()).cuidados.single.tipo, 'Rega');
  });
}
