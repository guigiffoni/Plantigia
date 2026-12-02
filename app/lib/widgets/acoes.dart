import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../core/theme.dart';
import '../data/catalogo_repositorio.dart';
import '../data/models.dart';
import '../data/plantigia_api.dart';
import '../state/eventos.dart';
import 'comum.dart';

// ───────────────────────── Adicionar às minhas plantas ─────────────────────────

/// Pede o apelido e chama POST /minhas-plantas. Retorna o item criado.
Future<MinhaPlanta?> adicionarAsMinhasPlantas(BuildContext context, Planta planta) async {
  final criada = await showDialog<MinhaPlanta>(
    context: context,
    builder: (_) => _DialogoApelido(planta: planta),
  );
  if (criada != null && context.mounted) {
    context.read<Eventos>().minhasPlantasMudaram();
    mostrarMensagem(context, '“${criada.apelido}” foi adicionada às suas plantas.');
  }
  return criada;
}

class _DialogoApelido extends StatefulWidget {
  const _DialogoApelido({required this.planta});
  final Planta planta;

  @override
  State<_DialogoApelido> createState() => _DialogoApelidoState();
}

class _DialogoApelidoState extends State<_DialogoApelido> {
  late final TextEditingController _apelido =
      TextEditingController(text: widget.planta.nomePopular);
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _apelido.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final apelido = _apelido.text.trim();
    if (apelido.isEmpty) {
      setState(() => _erro = 'Dê um apelido para reconhecer esta planta.');
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      final criada =
          await context.read<PlantigiaApi>().adicionarMinhaPlanta(widget.planta.id, apelido);
      if (mounted) Navigator.pop(context, criada);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = e.code == 'APELIDO_EM_USO'
            ? 'Você já tem uma planta com esse apelido.'
            : (e.erroDoCampo('apelido') ?? e.mensagemAmigavel);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      title: const Text('Adicionar às minhas plantas'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${widget.planta.nomePopular} · ${widget.planta.nomeCientifico}',
            style: const TextStyle(color: Cores.textoSec, fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _apelido,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 80,
            decoration: decoracaoCampo(
              'Apelido',
              dica: 'Ex.: Manjericão da janela',
              icone: Icons.label_rounded,
              erro: _erro,
            ),
            onSubmitted: (_) => _salvar(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _enviando ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: _enviando ? null : _salvar,
          child: _enviando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Adicionar'),
        ),
      ],
    );
  }
}

// ───────────────────────── Escolher planta do catálogo ─────────────────────────

Future<Planta?> escolherPlantaDoCatalogo(BuildContext context) {
  return showModalBottomSheet<Planta>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Cores.fundo,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const FractionallySizedBox(heightFactor: 0.88, child: _SeletorPlanta()),
  );
}

class _SeletorPlanta extends StatefulWidget {
  const _SeletorPlanta();

  @override
  State<_SeletorPlanta> createState() => _SeletorPlantaState();
}

class _SeletorPlantaState extends State<_SeletorPlanta> {
  final _busca = TextEditingController();
  Timer? _espera;
  List<Planta> _plantas = const [];
  bool _carregando = true;
  bool _offline = false;
  Object? _erro;
  int _requisicao = 0;

  @override
  void initState() {
    super.initState();
    _buscar();
  }

  @override
  void dispose() {
    _espera?.cancel();
    _busca.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    final id = ++_requisicao;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final r = await context.read<CatalogoRepositorio>().buscar(_busca.text, limite: 30);
      if (!mounted || id != _requisicao) return;
      setState(() {
        _plantas = r.plantas;
        _offline = r.offline;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted || id != _requisicao) return;
      setState(() {
        _erro = e;
        _carregando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CabecalhoSheet('Escolha a espécie', subtitulo: 'Busque por nome popular ou científico.'),
          TextField(
            controller: _busca,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: decoracaoCampo('Buscar no catálogo', icone: Icons.search_rounded),
            onChanged: (_) {
              _espera?.cancel();
              _espera = Timer(const Duration(milliseconds: 350), _buscar);
            },
          ),
          if (_offline) ...[const SizedBox(height: 10), const BannerOffline()],
          const SizedBox(height: 8),
          Expanded(
            child: _carregando
                ? const Carregando()
                : _erro != null
                    ? EstadoErro(erro: _erro!, onTentar: _buscar)
                    : _plantas.isEmpty
                        ? const EstadoVazio(
                            icone: Icons.search_off_rounded,
                            titulo: 'Nenhuma planta encontrada',
                          )
                        : ListView.separated(
                            itemCount: _plantas.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (_, i) {
                              final p = _plantas[i];
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                                leading: ImagemPlanta(plantaId: p.id, temImagem: p.temImagem, tamanho: 44, raio: 10),
                                title: Text(p.nomePopular, style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(
                                  p.nomeCientifico,
                                  style: const TextStyle(fontStyle: FontStyle.italic),
                                ),
                                trailing: const Icon(Icons.chevron_right_rounded, color: Cores.textoSec),
                                onTap: () => Navigator.pop(context, p),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Leitura manual ─────────────────────────

/// Bottom sheet para POST /dispositivos/:id/leituras. Retorna true se gravou.
Future<bool> registrarLeituraManual(
  BuildContext context, {
  int? dispositivoId,
  int? plantaId,
}) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Cores.fundo,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _LeituraManual(dispositivoId: dispositivoId, plantaId: plantaId),
  );
  if (r == true && context.mounted) {
    context.read<Eventos>().minhasPlantasMudaram();
    mostrarMensagem(context, 'Leitura registrada.');
  }
  return r ?? false;
}

class _LeituraManual extends StatefulWidget {
  const _LeituraManual({this.dispositivoId, this.plantaId});
  final int? dispositivoId;
  final int? plantaId;

  @override
  State<_LeituraManual> createState() => _LeituraManualState();
}

class _LeituraManualState extends State<_LeituraManual> {
  final _form = GlobalKey<FormState>();
  final _temperatura = TextEditingController();
  final _umidadeAr = TextEditingController();
  final _umidadeSolo = TextEditingController();

  List<Dispositivo>? _dispositivos;
  List<MinhaPlanta> _minhas = const [];
  int? _dispositivoId;
  int? _plantaId;
  Object? _erroCarga;
  String? _erroEnvio;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _dispositivoId = widget.dispositivoId;
    _plantaId = widget.plantaId;
    _carregar();
  }

  @override
  void dispose() {
    _temperatura.dispose();
    _umidadeAr.dispose();
    _umidadeSolo.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final api = context.read<PlantigiaApi>();
    setState(() => _erroCarga = null);
    try {
      final resultados = await Future.wait([api.dispositivos(), api.minhasPlantas()]);
      if (!mounted) return;
      final dispositivos = resultados[0] as List<Dispositivo>;
      final minhas = resultados[1] as List<MinhaPlanta>;
      setState(() {
        _dispositivos = dispositivos;
        _minhas = minhas;
        if (_dispositivoId == null && dispositivos.length == 1) _dispositivoId = dispositivos.first.id;
      });
    } catch (e) {
      if (mounted) setState(() => _erroCarga = e);
    }
  }

  double? _valor(TextEditingController c) {
    final t = c.text.trim().replaceAll(',', '.');
    if (t.isEmpty) return null;
    return double.tryParse(t);
  }

  String? _validarFaixa(String? texto, double min, double max) {
    final t = (texto ?? '').trim().replaceAll(',', '.');
    if (t.isEmpty) return null;
    final v = double.tryParse(t);
    if (v == null) return 'Número inválido';
    if (v < min || v > max) return 'Use de ${min.toInt()} a ${max.toInt()}';
    return null;
  }

  Future<void> _enviar() async {
    if (_dispositivoId == null) {
      setState(() => _erroEnvio = 'Escolha o dispositivo que fez a medição.');
      return;
    }
    if (!_form.currentState!.validate()) return;
    final temperatura = _valor(_temperatura);
    final umidadeAr = _valor(_umidadeAr);
    final umidadeSolo = _valor(_umidadeSolo);
    if (temperatura == null && umidadeAr == null && umidadeSolo == null) {
      setState(() => _erroEnvio = 'Informe ao menos uma medida.');
      return;
    }
    setState(() {
      _enviando = true;
      _erroEnvio = null;
    });
    try {
      await context.read<PlantigiaApi>().enviarLeitura(
            _dispositivoId!,
            temperatura: temperatura,
            umidadeAr: umidadeAr,
            umidadeSolo: umidadeSolo,
            plantaId: _plantaId,
          );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erroEnvio = e.mensagemAmigavel;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatos = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,-]'))];
    final dispositivos = _dispositivos;

    // Plantas únicas por espécie (a leitura é ligada ao id do catálogo).
    final especies = <int, MinhaPlanta>{};
    for (final m in _minhas) {
      especies.putIfAbsent(m.planta.id, () => m);
    }

    Widget conteudo;
    if (_erroCarga != null) {
      conteudo = EstadoErro(erro: _erroCarga!, onTentar: _carregar);
    } else if (dispositivos == null) {
      conteudo = const Carregando();
    } else if (dispositivos.isEmpty) {
      conteudo = const EstadoVazio(
        icone: Icons.sensors_rounded,
        titulo: 'Nenhum dispositivo cadastrado',
        mensagem: 'Cadastre um sensor em Perfil › Sensores para registrar leituras.',
      );
    } else {
      conteudo = Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Rotulo('Dispositivo'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in dispositivos)
                  ChoiceChip(
                    label: Text(d.nomeExibicao),
                    selected: _dispositivoId == d.id,
                    onSelected: (_) => setState(() => _dispositivoId = d.id),
                  ),
              ],
            ),
            if (especies.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Rotulo('Planta medida'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Nenhuma'),
                    selected: _plantaId == null,
                    onSelected: (_) => setState(() => _plantaId = null),
                  ),
                  for (final m in especies.values)
                    ChoiceChip(
                      label: Text(m.planta.nomePopular),
                      selected: _plantaId == m.planta.id,
                      onSelected: (_) => setState(() => _plantaId = m.planta.id),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            TextFormField(
              controller: _umidadeSolo,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: formatos,
              decoration: decoracaoCampo('Umidade do solo (%)', icone: Icons.grass_rounded),
              validator: (v) => _validarFaixa(v, 0, 100),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _temperatura,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    inputFormatters: formatos,
                    decoration: decoracaoCampo('Temperatura (°C)', icone: Icons.thermostat_rounded),
                    validator: (v) => _validarFaixa(v, -50, 70),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _umidadeAr,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: formatos,
                    decoration: decoracaoCampo('Umidade do ar (%)', icone: Icons.water_rounded),
                    validator: (v) => _validarFaixa(v, 0, 100),
                  ),
                ),
              ],
            ),
            if (_erroEnvio != null) ...[
              const SizedBox(height: 12),
              Text(_erroEnvio!, style: const TextStyle(color: Cores.erro, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _enviando ? null : _enviar,
              icon: _enviando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded),
              label: const Text('Registrar leitura'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CabecalhoSheet(
              'Leitura manual',
              subtitulo: 'Normalmente o ESP32 envia via MQTT; use isto para testes ou medições à mão.',
            ),
            conteudo,
          ],
        ),
      ),
    );
  }
}
