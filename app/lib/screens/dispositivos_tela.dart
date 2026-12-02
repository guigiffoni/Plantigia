import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../core/formato.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/plantigia_api.dart';
import '../widgets/acoes.dart';
import '../widgets/comum.dart';

final _identificadorValido = RegExp(r'^[A-Za-z0-9._-]{3,64}$');

/// Sensores ESP32 do usuário (GET/POST/DELETE /dispositivos).
class DispositivosTela extends StatefulWidget {
  const DispositivosTela({super.key});

  @override
  State<DispositivosTela> createState() => _DispositivosTelaState();
}

class _DispositivosTelaState extends State<DispositivosTela> {
  late final PlantigiaApi _api;
  List<Dispositivo>? _dispositivos;
  Object? _erro;

  @override
  void initState() {
    super.initState();
    _api = context.read<PlantigiaApi>();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _erro = null);
    try {
      final lista = await _api.dispositivos();
      if (mounted) setState(() => _dispositivos = lista);
    } catch (e) {
      if (mounted) setState(() => _erro = e);
    }
  }

  Future<void> _adicionar() async {
    final criado = await showDialog<Dispositivo>(
      context: context,
      builder: (_) => const _DialogoDispositivo(),
    );
    if (criado != null && mounted) {
      mostrarMensagem(context, '${criado.nomeExibicao} foi cadastrado.');
      _carregar();
    }
  }

  Future<void> _remover(Dispositivo d) async {
    final ok = await confirmar(
      context,
      titulo: 'Remover ${d.nomeExibicao}?',
      mensagem: 'Todas as leituras enviadas por este dispositivo também serão apagadas.',
      textoConfirmar: 'Remover',
      perigo: true,
    );
    if (!ok || !mounted) return;
    try {
      await _api.removerDispositivo(d.id);
      if (!mounted) return;
      mostrarMensagem(context, '${d.nomeExibicao} foi removido.');
      _carregar();
    } catch (e) {
      if (mounted) mostrarMensagem(context, mensagemDeErro(e), erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lista = _dispositivos;
    Widget corpo;
    if (lista == null && _erro != null) {
      corpo = EstadoErro(erro: _erro!, onTentar: _carregar);
    } else if (lista == null) {
      corpo = const Carregando();
    } else {
      corpo = RefreshIndicator(
        color: Cores.verde,
        onRefresh: _carregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
          children: [
            const _ComoConectar(),
            const SizedBox(height: 16),
            if (lista.isEmpty)
              const EstadoVazio(
                icone: Icons.sensors_rounded,
                titulo: 'Nenhum sensor cadastrado',
                mensagem: 'Cadastre o identificador do seu ESP32 para receber as leituras.',
              )
            else
              for (final d in lista) ...[
                _CartaoDispositivo(
                  dispositivo: d,
                  onLeitura: () async {
                    final ok = await registrarLeituraManual(context, dispositivoId: d.id);
                    if (ok) _carregar();
                  },
                  onRemover: () => _remover(d),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Sensores')),
      body: corpo,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _adicionar,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Novo sensor'),
      ),
    );
  }
}

class _ComoConectar extends StatelessWidget {
  const _ComoConectar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Cores.floresta, borderRadius: BorderRadius.circular(18)),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.memory_rounded, color: Cores.limao),
              SizedBox(width: 8),
              Text('Como o ESP32 envia dados', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ],
          ),
          SizedBox(height: 10),
          Text(
            'Cadastre o identificador aqui e publique as leituras no tópico MQTT:',
            style: TextStyle(color: Cores.claro1),
          ),
          SizedBox(height: 8),
          SelectableText(
            'plantigia/<identificador>/leituras',
            style: TextStyle(color: Cores.limao, fontFamily: 'monospace', fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8),
          Text(
            'Payload: temperatura, umidadeAr, umidadeSolo e plantaId (opcional).',
            style: TextStyle(color: Cores.claro2, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _CartaoDispositivo extends StatelessWidget {
  const _CartaoDispositivo({
    required this.dispositivo,
    required this.onLeitura,
    required this.onRemover,
  });

  final Dispositivo dispositivo;
  final VoidCallback onLeitura;
  final VoidCallback onRemover;

  @override
  Widget build(BuildContext context) {
    final d = dispositivo;
    final online = d.online;
    return Painel(
      padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
      onTap: onLeitura,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: online ? Cores.painel : const Color(0xFFF1F4F2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.sensors_rounded, color: online ? Cores.verde : Cores.textoSec),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.nomeExibicao,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Cores.floresta),
                ),
                Text(
                  d.identificador,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: Cores.textoSec),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: online ? Cores.limao : Cores.claro2,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        d.ultimaComunicacaoEm == null
                            ? 'Nunca comunicou'
                            : '${online ? 'Online' : 'Offline'} · ${relativo(d.ultimaComunicacaoEm!)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: online ? Cores.oliva : Cores.textoSec,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'leitura') onLeitura();
              if (v == 'remover') onRemover();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'leitura', child: Text('Registrar leitura manual')),
              PopupMenuItem(
                value: 'remover',
                child: Text('Remover sensor', style: TextStyle(color: Cores.erro)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DialogoDispositivo extends StatefulWidget {
  const _DialogoDispositivo();

  @override
  State<_DialogoDispositivo> createState() => _DialogoDispositivoState();
}

class _DialogoDispositivoState extends State<_DialogoDispositivo> {
  final _form = GlobalKey<FormState>();
  final _identificador = TextEditingController();
  final _nome = TextEditingController();
  bool _enviando = false;
  String? _erroId;
  String? _erro;

  @override
  void dispose() {
    _identificador.dispose();
    _nome.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    setState(() {
      _erroId = null;
      _erro = null;
    });
    if (!_form.currentState!.validate()) return;
    setState(() => _enviando = true);
    try {
      final d = await context
          .read<PlantigiaApi>()
          .criarDispositivo(_identificador.text.trim(), nome: _nome.text);
      if (mounted) Navigator.pop(context, d);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        if (e.code == 'DISPOSITIVO_EM_USO') {
          _erroId = 'Esse identificador já está cadastrado.';
        } else {
          _erroId = e.erroDoCampo('identificador');
          _erro = _erroId == null ? e.mensagemAmigavel : null;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      title: const Text('Novo sensor'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _identificador,
              autofocus: true,
              autocorrect: false,
              decoration: decoracaoCampo(
                'Identificador *',
                dica: 'ESP32-DEMO-01',
                icone: Icons.qr_code_rounded,
                erro: _erroId,
              ),
              validator: (v) => _identificadorValido.hasMatch((v ?? '').trim())
                  ? null
                  : '3 a 64 caracteres: letras, números, ponto, _ ou -',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nome,
              textCapitalization: TextCapitalization.sentences,
              decoration: decoracaoCampo('Nome', dica: 'Horta da varanda', icone: Icons.label_rounded),
            ),
            if (_erro != null) ...[
              const SizedBox(height: 12),
              Text(_erro!, style: const TextStyle(color: Cores.erro)),
            ],
          ],
        ),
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
              : const Text('Cadastrar'),
        ),
      ],
    );
  }
}
