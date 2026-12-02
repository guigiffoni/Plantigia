import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../core/theme.dart';
import '../data/catalogo_repositorio.dart';
import '../data/models.dart';
import '../data/plantigia_api.dart';
import '../widgets/acoes.dart';
import '../widgets/comum.dart';
import 'planta_form_tela.dart';

/// Ficha completa de uma planta do catálogo (GET /plantas/:id).
/// Retorna `true` no pop quando o catálogo mudou (edição/exclusão).
class PlantaDetalheTela extends StatefulWidget {
  const PlantaDetalheTela({super.key, required this.plantaId, this.previa});

  final int plantaId;
  final Planta? previa;

  @override
  State<PlantaDetalheTela> createState() => _PlantaDetalheTelaState();
}

class _PlantaDetalheTelaState extends State<PlantaDetalheTela> {
  Planta? _planta;
  bool _offline = false;
  Object? _erro;
  bool _carregando = true;
  bool _mudou = false;
  int _versaoImagem = 0;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _planta = widget.previa;
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final r = await context.read<CatalogoRepositorio>().detalhe(widget.plantaId);
      if (!mounted) return;
      setState(() {
        _planta = r.planta;
        _offline = r.offline;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e;
        _carregando = false;
      });
    }
  }

  void _erroCuradoria(Object e) {
    mostrarMensagem(context, mensagemDeErro(e), erro: true);
  }

  Future<void> _editar() async {
    final p = _planta;
    if (p == null) return;
    final atualizada = await Navigator.push<Planta>(
      context,
      MaterialPageRoute(builder: (_) => PlantaFormTela(planta: p)),
    );
    if (atualizada != null && mounted) {
      setState(() {
        _planta = atualizada;
        _mudou = true;
      });
      mostrarMensagem(context, 'Ficha atualizada.');
    }
  }

  Future<void> _trocarImagem() async {
    final arquivo = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );
    if (arquivo == null || !mounted) return;
    final bytes = await arquivo.readAsBytes();
    if (!mounted) return;
    if (bytes.length > 1024 * 1024) {
      mostrarMensagem(context, 'A imagem passou de 1 MB. Escolha uma menor.', erro: true);
      return;
    }
    setState(() => _ocupado = true);
    try {
      await context.read<PlantigiaApi>().enviarImagem(widget.plantaId, bytes);
      if (!mounted) return;
      imageCache.clear();
      setState(() {
        _versaoImagem = DateTime.now().millisecondsSinceEpoch;
        _mudou = true;
      });
      mostrarMensagem(context, 'Imagem atualizada.');
      _carregar();
    } catch (e) {
      if (mounted) _erroCuradoria(e);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _removerImagem() async {
    final ok = await confirmar(
      context,
      titulo: 'Remover imagem?',
      mensagem: 'A planta ficará sem foto no catálogo.',
      textoConfirmar: 'Remover',
      perigo: true,
    );
    if (!ok || !mounted) return;
    setState(() => _ocupado = true);
    try {
      await context.read<PlantigiaApi>().removerImagem(widget.plantaId);
      if (!mounted) return;
      setState(() => _mudou = true);
      mostrarMensagem(context, 'Imagem removida.');
      _carregar();
    } catch (e) {
      if (mounted) _erroCuradoria(e);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _excluir() async {
    final p = _planta;
    if (p == null) return;
    final ok = await confirmar(
      context,
      titulo: 'Excluir ${p.nomePopular}?',
      mensagem: 'A planta sai do catálogo para todos os usuários. Essa ação não pode ser desfeita.',
      textoConfirmar: 'Excluir',
      perigo: true,
    );
    if (!ok || !mounted) return;
    setState(() => _ocupado = true);
    try {
      await context.read<PlantigiaApi>().excluirPlanta(p.id);
      if (!mounted) return;
      await context.read<CatalogoRepositorio>().esquecer(p.id);
      if (!mounted) return;
      mostrarMensagem(context, '${p.nomePopular} foi excluída do catálogo.');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _ocupado = false);
        _erroCuradoria(e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _planta;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _mudou);
      },
      child: Scaffold(
        body: p == null
            ? (_erro != null
                ? SafeArea(child: Column(children: [const BackButton(), Expanded(child: _erroOuNaoEncontrada())]))
                : const Carregando())
            : _conteudo(p),
        bottomNavigationBar: p == null
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: FilledButton.icon(
                    onPressed: _offline ? null : () => adicionarAsMinhasPlantas(context, p),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Adicionar às minhas plantas'),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _erroOuNaoEncontrada() {
    final e = _erro;
    if (e is ApiException && e.naoEncontrado) {
      return const EstadoVazio(
        icone: Icons.search_off_rounded,
        titulo: 'Planta não encontrada',
        mensagem: 'Ela pode ter sido removida do catálogo.',
      );
    }
    return EstadoErro(erro: e!, onTentar: _carregar);
  }

  Widget _conteudo(Planta p) {
    final mostrarImagem = p.temImagem != false;
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: mostrarImagem ? 260 : 160,
          backgroundColor: Cores.floresta,
          foregroundColor: Colors.white,
          title: Text(p.nomePopular),
          actions: [
            if (_ocupado)
              const Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
              ),
            PopupMenuButton<String>(
              tooltip: 'Curadoria',
              iconColor: Colors.white,
              enabled: !_ocupado && !_offline,
              onSelected: (v) {
                switch (v) {
                  case 'editar':
                    _editar();
                    break;
                  case 'imagem':
                    _trocarImagem();
                    break;
                  case 'semImagem':
                    _removerImagem();
                    break;
                  case 'excluir':
                    _excluir();
                    break;
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'editar', child: Text('Editar ficha')),
                const PopupMenuItem(value: 'imagem', child: Text('Trocar imagem')),
                if (p.temImagem == true)
                  const PopupMenuItem(value: 'semImagem', child: Text('Remover imagem')),
                const PopupMenuItem(
                  value: 'excluir',
                  child: Text('Excluir do catálogo', style: TextStyle(color: Cores.erro)),
                ),
              ],
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                if (mostrarImagem)
                  ImagemPlanta(
                    plantaId: p.id,
                    temImagem: p.temImagem,
                    raio: 0,
                    largura: double.infinity,
                    altura: double.infinity,
                    versao: _versaoImagem,
                  )
                else
                  const ColoredBox(color: Cores.floresta),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x8014532D), Color(0x0014532D), Color(0xCC14532D)],
                      stops: [0, 0.45, 1],
                    ),
                  ),
                ),
                if (!mostrarImagem)
                  const Center(child: Icon(Icons.eco_rounded, color: Cores.limao, size: 64)),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              if (_offline) ...[const BannerOffline(), const SizedBox(height: 14)],
              Text(p.nomePopular, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 2),
              Text(
                p.nomeCientifico,
                style: const TextStyle(fontStyle: FontStyle.italic, color: Cores.oliva, fontSize: 16),
              ),
              if (_carregando && !p.completa) ...[
                const SizedBox(height: 24),
                const LinearProgressIndicator(),
              ],
              if (p.descricao != null) ...[
                const SizedBox(height: 16),
                Text(p.descricao!, style: const TextStyle(fontSize: 15, height: 1.5)),
              ],
              const SizedBox(height: 20),
              _BlocoInfo(planta: p),
              if (p.temCiclo) ...[
                const TituloSecao('Ciclo de vida'),
                _Ciclo(planta: p),
              ],
              if (p.regioes.isNotEmpty) ...[
                const TituloSecao('Regiões'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final r in p.regioes) Etiqueta(r, icone: Icons.place_rounded)],
                ),
              ],
              if (p.cuidados.isNotEmpty) ...[
                const SizedBox(height: 8),
                const TituloSecao('Cuidados'),
                for (final c in p.cuidados) ...[
                  _Cuidado(cuidado: c),
                  const SizedBox(height: 8),
                ],
              ],
              if (p.fonte != null) ...[
                const SizedBox(height: 16),
                Text('Fonte: ${p.fonte}', style: const TextStyle(color: Cores.textoSec, fontSize: 12)),
              ],
            ]),
          ),
        ),
      ],
    );
  }
}

class _BlocoInfo extends StatelessWidget {
  const _BlocoInfo({required this.planta});
  final Planta planta;

  @override
  Widget build(BuildContext context) {
    final p = planta;
    return Painel(
      cor: Cores.painel,
      corBorda: Cores.painel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (p.temFaixaUmidade) ...[
            const Rotulo('Umidade ideal do solo'),
            const SizedBox(height: 6),
            Text(
              '${p.umidadeSoloMin!.round()}% a ${p.umidadeSoloMax!.round()}%',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Cores.floresta),
            ),
            const SizedBox(height: 8),
            BarraUmidade(min: p.umidadeSoloMin, max: p.umidadeSoloMax),
            const SizedBox(height: 16),
          ],
          _LinhaInfo(Icons.public_rounded, 'Perfil climático', p.perfilClimatico ?? 'Não informado'),
          const SizedBox(height: 12),
          _LinhaInfo(Icons.wb_sunny_rounded, 'Estação preferida', p.estacaoPreferida ?? 'Não informada'),
        ],
      ),
    );
  }
}

class _LinhaInfo extends StatelessWidget {
  const _LinhaInfo(this.icone, this.rotulo, this.valor);
  final IconData icone;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
          child: Icon(icone, size: 20, color: Cores.verde),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rotulo, style: const TextStyle(fontSize: 12, color: Cores.textoSec)),
              const SizedBox(height: 2),
              Text(valor, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Ciclo extends StatelessWidget {
  const _Ciclo({required this.planta});
  final Planta planta;

  @override
  Widget build(BuildContext context) {
    final etapas = <(String, int?, IconData)>[
      ('Germinação', planta.diasGerminacao, Icons.grass_rounded),
      ('Floração', planta.diasFloracao, Icons.local_florist_rounded),
      ('Amadurecimento', planta.diasAmadurecimento, Icons.spa_rounded),
    ];
    return Row(
      children: [
        for (var i = 0; i < etapas.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Metrica(
              icone: etapas[i].$3,
              rotulo: etapas[i].$1,
              valor: etapas[i].$2 == null ? '—' : '${etapas[i].$2} dias',
            ),
          ),
        ],
      ],
    );
  }
}

class _Cuidado extends StatelessWidget {
  const _Cuidado({required this.cuidado});
  final Cuidado cuidado;

  IconData get _icone {
    final t = cuidado.tipo.toLowerCase();
    if (t.contains('rega') || t.contains('água') || t.contains('agua')) return Icons.water_drop_rounded;
    if (t.contains('luz') || t.contains('sol')) return Icons.wb_sunny_rounded;
    if (t.contains('solo') || t.contains('adub')) return Icons.compost_rounded;
    if (t.contains('poda')) return Icons.content_cut_rounded;
    if (t.contains('praga')) return Icons.bug_report_rounded;
    return Icons.eco_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Painel(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_icone, color: Cores.verde, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cuidado.tipo, style: const TextStyle(fontWeight: FontWeight.w700, color: Cores.floresta)),
                const SizedBox(height: 4),
                Text(cuidado.descricao),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
