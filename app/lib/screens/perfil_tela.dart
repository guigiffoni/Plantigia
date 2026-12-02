import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/plantigia_api.dart';
import '../state/auth_controller.dart';
import '../widgets/comum.dart';
import 'dispositivos_tela.dart';

class PerfilTela extends StatefulWidget {
  const PerfilTela({super.key});

  @override
  State<PerfilTela> createState() => _PerfilTelaState();
}

class _PerfilTelaState extends State<PerfilTela> {
  StatusApi? _status;
  bool _verificando = false;
  String? _erroStatus;

  Future<void> _verificarApi() async {
    setState(() {
      _verificando = true;
      _erroStatus = null;
    });
    try {
      final s = await context.read<PlantigiaApi>().health();
      if (mounted) setState(() => _status = s);
    } catch (e) {
      if (mounted) setState(() => _erroStatus = mensagemDeErro(e));
    } finally {
      if (mounted) setState(() => _verificando = false);
    }
  }

  Future<void> _editarNome(Usuario usuario) async {
    final novo = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoNome(nomeAtual: usuario.nome),
    );
    if (novo != null && mounted) mostrarMensagem(context, 'Nome atualizado.');
  }

  Future<void> _sair() async {
    final ok = await confirmar(
      context,
      titulo: 'Sair da conta?',
      mensagem: 'Você precisará entrar de novo para ver suas plantas e sensores.',
      textoConfirmar: 'Sair',
    );
    if (ok && mounted) await context.read<AuthController>().sair();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<AuthController>().usuario;
    final baseUrl = context.read<ApiClient>().baseUrl;

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          if (usuario != null)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Cores.floresta, Cores.florestaMedia],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Cores.limao, width: 2.5),
                    ),
                    child: Text(
                      usuario.iniciais,
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          usuario.nome,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        Text('@${usuario.username}', style: const TextStyle(color: Cores.claro2)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Editar nome',
                    onPressed: () => _editarNome(usuario),
                    icon: const Icon(Icons.edit_rounded, color: Cores.limao),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          Painel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _Opcao(
                  icone: Icons.sensors_rounded,
                  titulo: 'Sensores',
                  subtitulo: 'Dispositivos ESP32 e leituras',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DispositivosTela()),
                  ),
                ),
                const Divider(),
                _Opcao(
                  icone: Icons.badge_rounded,
                  titulo: 'Editar nome',
                  subtitulo: usuario?.nome,
                  onTap: usuario == null ? null : () => _editarNome(usuario),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const TituloSecao('Servidor'),
          Painel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Endereço da API', style: TextStyle(fontSize: 12, color: Cores.textoSec)),
                const SizedBox(height: 2),
                SelectableText(
                  baseUrl,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13, color: Cores.floresta),
                ),
                const SizedBox(height: 12),
                if (_status != null)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Status('API', _status!.ok),
                      _Status('Banco de dados', _status!.bancoDisponivel),
                    ],
                  ),
                if (_erroStatus != null)
                  Text(_erroStatus!, style: const TextStyle(color: Cores.erro)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: _verificando ? null : _verificarApi,
                  icon: _verificando
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.wifi_tethering_rounded),
                  label: const Text('Verificar conexão'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'As recomendações combinam o perfil da planta, as leituras dos sensores e a previsão do '
            'tempo. Confira sempre se fazem sentido para a sua planta.',
            style: TextStyle(color: Cores.textoSec, fontSize: 12),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Cores.erro,
              side: const BorderSide(color: Color(0xFFF3C7C2), width: 1.5),
            ),
            onPressed: _sair,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sair'),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text('Plantigia 1.0', style: TextStyle(color: Cores.claro2, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao({required this.icone, required this.titulo, this.subtitulo, this.onTap});
  final IconData icone;
  final String titulo;
  final String? subtitulo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: Cores.painel, borderRadius: BorderRadius.circular(12)),
        child: Icon(icone, color: Cores.verde, size: 22),
      ),
      title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitulo == null ? null : Text(subtitulo!),
      trailing: const Icon(Icons.chevron_right_rounded, color: Cores.textoSec),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status(this.rotulo, this.ok);
  final String rotulo;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ok ? Cores.painel : Cores.erroSuave,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded, size: 16, color: ok ? Cores.verde : Cores.erro),
          const SizedBox(width: 6),
          Text(
            '$rotulo ${ok ? 'disponível' : 'indisponível'}',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ok ? Cores.floresta : Cores.erro),
          ),
        ],
      ),
    );
  }
}

class _DialogoNome extends StatefulWidget {
  const _DialogoNome({required this.nomeAtual});
  final String nomeAtual;

  @override
  State<_DialogoNome> createState() => _DialogoNomeState();
}

class _DialogoNomeState extends State<_DialogoNome> {
  late final _nome = TextEditingController(text: widget.nomeAtual);
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final t = _nome.text.trim();
    if (t.length < 2 || t.length > 120) {
      setState(() => _erro = 'O nome deve ter de 2 a 120 caracteres');
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await context.read<AuthController>().atualizarNome(t);
      if (mounted) Navigator.pop(context, t);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        _erro = e.erroDoCampo('nome') ?? e.mensagemAmigavel;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      title: const Text('Editar nome'),
      content: TextField(
        controller: _nome,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: decoracaoCampo('Nome', icone: Icons.badge_rounded, erro: _erro),
        onSubmitted: (_) => _salvar(),
      ),
      actions: [
        TextButton(
          onPressed: _salvando ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: _salvando ? null : _salvar,
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
