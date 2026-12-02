import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/catalogo_repositorio.dart';
import '../data/models.dart';
import '../widgets/comum.dart';
import 'planta_detalhe_tela.dart';
import 'planta_form_tela.dart';

class CatalogoTela extends StatefulWidget {
  const CatalogoTela({super.key});

  @override
  State<CatalogoTela> createState() => _CatalogoTelaState();
}

class _CatalogoTelaState extends State<CatalogoTela> {
  static const _limite = 20;

  final _busca = TextEditingController();
  final _rolagem = ScrollController();
  Timer? _espera;

  List<Planta> _plantas = [];
  int _total = 0;
  int _pagina = 1;
  bool _carregando = true;
  bool _carregandoMais = false;
  bool _offline = false;
  Object? _erro;
  int _requisicao = 0;

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(_aoRolar);
    _buscar();
  }

  @override
  void dispose() {
    _espera?.cancel();
    _busca.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  void _aoRolar() {
    if (_rolagem.position.pixels > _rolagem.position.maxScrollExtent - 300) _carregarMais();
  }

  Future<void> _buscar() async {
    final id = ++_requisicao;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final r = await context.read<CatalogoRepositorio>().buscar(_busca.text, pagina: 1, limite: _limite);
      if (!mounted || id != _requisicao) return;
      setState(() {
        _plantas = List.of(r.plantas);
        _total = r.total;
        _pagina = 1;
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

  Future<void> _carregarMais() async {
    if (_carregando || _carregandoMais || _plantas.length >= _total) return;
    final id = _requisicao;
    setState(() => _carregandoMais = true);
    try {
      final r = await context
          .read<CatalogoRepositorio>()
          .buscar(_busca.text, pagina: _pagina + 1, limite: _limite);
      if (!mounted || id != _requisicao) return;
      setState(() {
        _plantas.addAll(r.plantas);
        _pagina = r.pagina;
        _total = r.total;
        _offline = _offline || r.offline;
        if (r.plantas.isEmpty) _total = _plantas.length;
      });
    } catch (_) {
      // mantém o que já foi carregado
    } finally {
      if (mounted) setState(() => _carregandoMais = false);
    }
  }

  void _aoDigitar(String _) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 400), _buscar);
    setState(() {}); // atualiza o botão de limpar
  }

  Future<void> _novaPlanta() async {
    final criada = await Navigator.push<Planta>(
      context,
      MaterialPageRoute(builder: (_) => const PlantaFormTela()),
    );
    if (criada != null && mounted) {
      mostrarMensagem(context, '${criada.nomePopular} foi adicionada ao catálogo.');
      _buscar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Mais opções',
            onSelected: (v) {
              if (v == 'nova') _novaPlanta();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'nova',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.add_circle_outline_rounded),
                  title: Text('Cadastrar planta'),
                  subtitle: Text('Somente curadores'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              controller: _busca,
              onChanged: _aoDigitar,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _buscar(),
              decoration: decoracaoCampo(
                'Buscar por nome popular ou científico',
                icone: Icons.search_rounded,
                sufixo: _busca.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpar',
                        icon: const Icon(Icons.close_rounded, color: Cores.textoSec),
                        onPressed: () {
                          _busca.clear();
                          _buscar();
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          if (_offline)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: BannerOffline(),
            ),
          Expanded(child: _corpo()),
        ],
      ),
    );
  }

  Widget _corpo() {
    if (_carregando && _plantas.isEmpty) return const Carregando();
    if (_erro != null && _plantas.isEmpty) return EstadoErro(erro: _erro!, onTentar: _buscar);
    if (_plantas.isEmpty) {
      return EstadoVazio(
        icone: Icons.search_off_rounded,
        titulo: _busca.text.isEmpty ? 'Catálogo vazio' : 'Nada encontrado para “${_busca.text}”',
        mensagem: _offline
            ? 'Sem conexão: só aparecem plantas já consultadas neste aparelho.'
            : 'Tente outro nome — a busca ignora acentos e maiúsculas.',
      );
    }
    return RefreshIndicator(
      color: Cores.verde,
      onRefresh: _buscar,
      child: ListView.separated(
        controller: _rolagem,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: _plantas.length + 2,
        separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 4 : 10),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Text(
              '$_total ${_total == 1 ? 'planta' : 'plantas'}',
              style: const TextStyle(color: Cores.textoSec, fontSize: 13),
            );
          }
          if (i == _plantas.length + 1) {
            return _carregandoMais
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : const SizedBox(height: 8);
          }
          return CartaoPlantaCatalogo(planta: _plantas[i - 1], aoVoltar: _buscar);
        },
      ),
    );
  }
}

class CartaoPlantaCatalogo extends StatelessWidget {
  const CartaoPlantaCatalogo({super.key, required this.planta, this.aoVoltar});
  final Planta planta;
  final VoidCallback? aoVoltar;

  @override
  Widget build(BuildContext context) {
    return Painel(
      padding: const EdgeInsets.all(12),
      onTap: () async {
        final mudou = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => PlantaDetalheTela(plantaId: planta.id, previa: planta)),
        );
        if (mudou == true) aoVoltar?.call();
      },
      child: Row(
        children: [
          ImagemPlanta(plantaId: planta.id, temImagem: planta.temImagem, tamanho: 64),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  planta.nomePopular,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Cores.floresta),
                ),
                Text(
                  planta.nomeCientifico,
                  style: const TextStyle(fontStyle: FontStyle.italic, color: Cores.textoSec, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (planta.temFaixaUmidade)
                      Etiqueta(
                        'Solo ${planta.umidadeSoloMin!.round()}–${planta.umidadeSoloMax!.round()}%',
                        icone: Icons.water_drop_rounded,
                      ),
                    if (planta.estacaoPreferida != null)
                      Etiqueta(planta.estacaoPreferida!, icone: Icons.wb_sunny_rounded),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Cores.textoSec),
        ],
      ),
    );
  }
}
