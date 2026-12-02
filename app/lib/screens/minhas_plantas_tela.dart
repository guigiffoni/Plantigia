import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../core/formato.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/plantigia_api.dart';
import '../state/eventos.dart';
import '../widgets/acoes.dart';
import '../widgets/comum.dart';
import 'minha_planta_tela.dart';

class MinhasPlantasTela extends StatefulWidget {
  const MinhasPlantasTela({super.key, required this.onIrPara});
  final ValueChanged<int> onIrPara;

  @override
  State<MinhasPlantasTela> createState() => _MinhasPlantasTelaState();
}

class _MinhasPlantasTelaState extends State<MinhasPlantasTela> {
  late final Eventos _eventos;
  late final PlantigiaApi _api;
  List<MinhaPlanta>? _plantas;
  Object? _erro;

  @override
  void initState() {
    super.initState();
    _api = context.read<PlantigiaApi>();
    _eventos = context.read<Eventos>()..addListener(_carregar);
    _carregar();
  }

  @override
  void dispose() {
    _eventos.removeListener(_carregar);
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() => _erro = null);
    try {
      final lista = await _api.minhasPlantas();
      lista.sort((a, b) => a.apelido.toLowerCase().compareTo(b.apelido.toLowerCase()));
      if (mounted) setState(() => _plantas = lista);
    } catch (e) {
      if (mounted) setState(() => _erro = e);
    }
  }

  Future<void> _adicionar() async {
    final planta = await escolherPlantaDoCatalogo(context);
    if (planta == null || !mounted) return;
    await adicionarAsMinhasPlantas(context, planta);
  }

  Future<bool> _remover(MinhaPlanta m) async {
    final ok = await confirmar(
      context,
      titulo: 'Remover “${m.apelido}”?',
      mensagem: 'A planta sai da sua lista. As leituras dos sensores continuam guardadas.',
      textoConfirmar: 'Remover',
      perigo: true,
    );
    if (!ok || !mounted) return false;
    try {
      await _api.removerMinhaPlanta(m.id);
      if (!mounted) return true;
      setState(() => _plantas?.removeWhere((p) => p.id == m.id));
      _eventos.minhasPlantasMudaram();
      mostrarMensagem(context, '“${m.apelido}” foi removida.');
      return true;
    } catch (e) {
      if (mounted) mostrarMensagem(context, mensagemDeErro(e), erro: true);
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final plantas = _plantas;
    Widget corpo;
    if (plantas == null && _erro != null) {
      corpo = EstadoErro(erro: _erro!, onTentar: _carregar);
    } else if (plantas == null) {
      corpo = const Carregando();
    } else if (plantas.isEmpty) {
      corpo = EstadoVazio(
        icone: Icons.yard_rounded,
        titulo: 'Sua coleção está vazia',
        mensagem: 'Adicione plantas para receber recomendações de rega e acompanhar os sensores.',
        acao: Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: _adicionar,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Adicionar planta'),
            ),
            OutlinedButton.icon(
              onPressed: () => widget.onIrPara(2),
              icon: const Icon(Icons.photo_camera_rounded),
              label: const Text('Identificar'),
            ),
          ],
        ),
      );
    } else {
      corpo = RefreshIndicator(
        color: Cores.verde,
        onRefresh: _carregar,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
          itemCount: plantas.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final m = plantas[i];
            return Dismissible(
              key: ValueKey(m.id),
              direction: DismissDirection.endToStart,
              confirmDismiss: (_) => _remover(m),
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                decoration: BoxDecoration(color: Cores.erroSuave, borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.delete_outline_rounded, color: Cores.erro),
              ),
              child: Painel(
                padding: const EdgeInsets.all(12),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => MinhaPlantaTela(minha: m)),
                ),
                child: Row(
                  children: [
                    ImagemPlanta(plantaId: m.planta.id, temImagem: m.planta.temImagem, tamanho: 60),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.apelido,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Cores.floresta),
                          ),
                          Text(
                            '${m.planta.nomePopular} · ${m.planta.nomeCientifico}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Cores.textoSec, fontSize: 13),
                          ),
                          if (m.criadoEm != null) ...[
                            const SizedBox(height: 6),
                            Etiqueta('Desde ${dataCurta(m.criadoEm!)}', icone: Icons.event_rounded),
                          ],
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: Cores.textoSec),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Minhas plantas')),
      body: corpo,
      floatingActionButton: (plantas?.isNotEmpty ?? false)
          ? FloatingActionButton.extended(
              onPressed: _adicionar,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Adicionar'),
            )
          : null,
    );
  }
}
