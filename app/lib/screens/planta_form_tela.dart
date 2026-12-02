import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../core/theme.dart';
import '../data/catalogo_repositorio.dart';
import '../data/models.dart';
import '../data/plantigia_api.dart';
import '../widgets/comum.dart';
import 'auth/login_tela.dart' show CaixaErro;

class _CuidadoEditavel {
  _CuidadoEditavel({String tipo = '', String descricao = ''})
      : tipo = TextEditingController(text: tipo),
        descricao = TextEditingController(text: descricao);

  final TextEditingController tipo;
  final TextEditingController descricao;

  void dispose() {
    tipo.dispose();
    descricao.dispose();
  }
}

/// Cadastro/edição de planta do catálogo (curadoria: POST/PUT /plantas).
class PlantaFormTela extends StatefulWidget {
  const PlantaFormTela({super.key, this.planta});
  final Planta? planta;

  @override
  State<PlantaFormTela> createState() => _PlantaFormTelaState();
}

class _PlantaFormTelaState extends State<PlantaFormTela> {
  final _form = GlobalKey<FormState>();

  late final _nomePopular = TextEditingController(text: widget.planta?.nomePopular);
  late final _nomeCientifico = TextEditingController(text: widget.planta?.nomeCientifico);
  late final _descricao = TextEditingController(text: widget.planta?.descricao);
  late final _perfil = TextEditingController(text: widget.planta?.perfilClimatico);
  late final _estacao = TextEditingController(text: widget.planta?.estacaoPreferida);
  late final _umidMin = TextEditingController(text: _txt(widget.planta?.umidadeSoloMin));
  late final _umidMax = TextEditingController(text: _txt(widget.planta?.umidadeSoloMax));
  late final _germinacao = TextEditingController(text: widget.planta?.diasGerminacao?.toString());
  late final _floracao = TextEditingController(text: widget.planta?.diasFloracao?.toString());
  late final _amadurecimento = TextEditingController(text: widget.planta?.diasAmadurecimento?.toString());
  late final _fonte = TextEditingController(text: widget.planta?.fonte ?? 'Curadoria Plantigia');
  final _novaRegiao = TextEditingController();

  late final List<String> _regioes = List.of(widget.planta?.regioes ?? const []);
  late final List<_CuidadoEditavel> _cuidados = [
    for (final c in widget.planta?.cuidados ?? const <Cuidado>[])
      _CuidadoEditavel(tipo: c.tipo, descricao: c.descricao),
  ];

  bool _salvando = false;
  String? _erro;
  Map<String, String> _errosCampo = const {};

  bool get _editando => widget.planta != null;

  static String? _txt(double? v) {
    if (v == null) return null;
    return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  }

  @override
  void dispose() {
    for (final c in [
      _nomePopular, _nomeCientifico, _descricao, _perfil, _estacao, _umidMin, _umidMax,
      _germinacao, _floracao, _amadurecimento, _fonte, _novaRegiao,
    ]) {
      c.dispose();
    }
    for (final c in _cuidados) {
      c.dispose();
    }
    super.dispose();
  }

  double? _decimal(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  int? _inteiro(TextEditingController c) => int.tryParse(c.text.trim());

  String? _texto(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Map<String, dynamic> _dados() {
    final dados = <String, dynamic>{
      'nomePopular': _nomePopular.text.trim(),
      'nomeCientifico': _nomeCientifico.text.trim(),
      'descricao': _texto(_descricao),
      'perfilClimatico': _texto(_perfil),
      'estacaoPreferida': _texto(_estacao),
      'umidadeSoloMin': _decimal(_umidMin),
      'umidadeSoloMax': _decimal(_umidMax),
      'diasGerminacao': _inteiro(_germinacao),
      'diasFloracao': _inteiro(_floracao),
      'diasAmadurecimento': _inteiro(_amadurecimento),
      'fonte': _texto(_fonte),
      'regioes': _regioes,
      'cuidados': [
        for (final c in _cuidados)
          if (c.tipo.text.trim().isNotEmpty && c.descricao.text.trim().isNotEmpty)
            {'tipo': c.tipo.text.trim(), 'descricao': c.descricao.text.trim()},
      ],
    };
    dados.removeWhere((_, v) => v == null);
    return dados;
  }

  void _adicionarRegiao() {
    final r = _novaRegiao.text.trim();
    if (r.isEmpty || _regioes.contains(r) || _regioes.length >= 30) return;
    setState(() {
      _regioes.add(r);
      _novaRegiao.clear();
    });
  }

  Future<void> _salvar() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _erro = null;
      _errosCampo = const {};
    });
    if (!_form.currentState!.validate()) return;
    setState(() => _salvando = true);
    final api = context.read<PlantigiaApi>();
    final catalogo = context.read<CatalogoRepositorio>();
    try {
      final planta = _editando
          ? await api.atualizarPlanta(widget.planta!.id, _dados())
          : await api.criarPlanta(_dados());
      await catalogo.guardar(planta);
      if (mounted) Navigator.pop(context, planta);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        if (e.code == 'NOME_CIENTIFICO_EM_USO') {
          _errosCampo = {'nomeCientifico': 'Já existe uma planta com esse nome científico.'};
        } else if (e.code == 'VALIDACAO' && e.details.isNotEmpty) {
          _errosCampo = e.errosPorCampo;
          _erro = 'Revise os campos destacados.';
        } else {
          _erro = e.mensagemAmigavel;
        }
      });
    }
  }

  String? _obrigatorio(String? v, int min, int max) {
    final t = (v ?? '').trim();
    if (t.length < min) return 'Obrigatório (mín. $min caracteres)';
    if (t.length > max) return 'Máximo de $max caracteres';
    return null;
  }

  String? _faixa(String? v) {
    final t = (v ?? '').trim().replaceAll(',', '.');
    if (t.isEmpty) return null;
    final n = double.tryParse(t);
    if (n == null || n < 0 || n > 100) return '0 a 100';
    return null;
  }

  String? _dias(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    final n = int.tryParse(t);
    if (n == null || n < 0) return 'Inteiro ≥ 0';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final soNumeros = [FilteringTextInputFormatter.digitsOnly];
    final decimais = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
    const espaco = SizedBox(height: 12);

    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar planta' : 'Nova planta')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const Rotulo('Identificação'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _nomePopular,
              textCapitalization: TextCapitalization.sentences,
              decoration: decoracaoCampo('Nome popular *', erro: _errosCampo['nomePopular']),
              validator: (v) => _obrigatorio(v, 2, 160),
            ),
            espaco,
            TextFormField(
              controller: _nomeCientifico,
              decoration: decoracaoCampo('Nome científico *', dica: 'Ocimum basilicum', erro: _errosCampo['nomeCientifico']),
              validator: (v) => _obrigatorio(v, 2, 200),
            ),
            espaco,
            TextFormField(
              controller: _descricao,
              minLines: 3,
              maxLines: 6,
              maxLength: 4000,
              textCapitalization: TextCapitalization.sentences,
              decoration: decoracaoCampo('Descrição', erro: _errosCampo['descricao']),
            ),
            const SizedBox(height: 8),
            const Rotulo('Clima e solo'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _perfil,
              decoration: decoracaoCampo('Perfil climático', dica: 'Tropical e subtropical', erro: _errosCampo['perfilClimatico']),
              validator: (v) => (v ?? '').length > 200 ? 'Máximo de 200 caracteres' : null,
            ),
            espaco,
            TextFormField(
              controller: _estacao,
              decoration: decoracaoCampo('Estação preferida', dica: 'Primavera e verão', erro: _errosCampo['estacaoPreferida']),
              validator: (v) => (v ?? '').length > 120 ? 'Máximo de 120 caracteres' : null,
            ),
            espaco,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _umidMin,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: decimais,
                    decoration: decoracaoCampo('Umidade mín. (%)', erro: _errosCampo['umidadeSoloMin']),
                    validator: _faixa,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _umidMax,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: decimais,
                    decoration: decoracaoCampo('Umidade máx. (%)', erro: _errosCampo['umidadeSoloMax']),
                    validator: (v) {
                      final f = _faixa(v);
                      if (f != null) return f;
                      final min = _decimal(_umidMin);
                      final max = _decimal(_umidMax);
                      if (min != null && max != null && max < min) return 'Menor que o mínimo';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Rotulo('Ciclo (dias)'),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _germinacao,
                    keyboardType: TextInputType.number,
                    inputFormatters: soNumeros,
                    decoration: decoracaoCampo('Germinação', erro: _errosCampo['diasGerminacao']),
                    validator: _dias,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _floracao,
                    keyboardType: TextInputType.number,
                    inputFormatters: soNumeros,
                    decoration: decoracaoCampo('Floração', erro: _errosCampo['diasFloracao']),
                    validator: _dias,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _amadurecimento,
                    keyboardType: TextInputType.number,
                    inputFormatters: soNumeros,
                    decoration: decoracaoCampo('Maturação', erro: _errosCampo['diasAmadurecimento']),
                    validator: _dias,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Rotulo('Regiões'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _novaRegiao,
                    textCapitalization: TextCapitalization.words,
                    onSubmitted: (_) => _adicionarRegiao(),
                    decoration: decoracaoCampo('Adicionar região', dica: 'Sudeste'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _adicionarRegiao,
                  icon: const Icon(Icons.add_rounded),
                  style: IconButton.styleFrom(backgroundColor: Cores.verde, minimumSize: const Size(52, 52)),
                ),
              ],
            ),
            if (_regioes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in _regioes)
                    InputChip(
                      label: Text(r),
                      onDeleted: () => setState(() => _regioes.remove(r)),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(child: Rotulo('Cuidados')),
                TextButton.icon(
                  onPressed: _cuidados.length >= 30
                      ? null
                      : () => setState(() => _cuidados.add(_CuidadoEditavel())),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Adicionar'),
                ),
              ],
            ),
            if (_cuidados.isEmpty)
              const Text('Nenhum cuidado cadastrado.', style: TextStyle(color: Cores.textoSec)),
            for (var i = 0; i < _cuidados.length; i++) ...[
              Painel(
                key: ObjectKey(_cuidados[i]),
                padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _cuidados[i].tipo,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: decoracaoCampo('Tipo', dica: 'Rega, Luz, Solo…'),
                            validator: (v) => (v ?? '').length > 60 ? 'Máximo de 60 caracteres' : null,
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _cuidados[i].descricao,
                            minLines: 2,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: decoracaoCampo('Descrição'),
                            validator: (v) => (v ?? '').length > 1000 ? 'Máximo de 1000 caracteres' : null,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remover cuidado',
                      icon: const Icon(Icons.delete_outline_rounded, color: Cores.erro),
                      onPressed: () {
                        final removido = _cuidados[i];
                        setState(() => _cuidados.removeAt(i));
                        WidgetsBinding.instance.addPostFrameCallback((_) => removido.dispose());
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 10),
            TextFormField(
              controller: _fonte,
              decoration: decoracaoCampo('Fonte', erro: _errosCampo['fonte']),
              validator: (v) => (v ?? '').length > 60 ? 'Máximo de 60 caracteres' : null,
            ),
            if (_erro != null) ...[
              const SizedBox(height: 16),
              CaixaErro(_erro!),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _salvando ? null : _salvar,
              child: _salvando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(_editando ? 'Salvar alterações' : 'Cadastrar planta'),
            ),
          ],
        ),
      ),
    );
  }
}
