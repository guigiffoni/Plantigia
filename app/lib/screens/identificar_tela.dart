import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../core/formato.dart';
import '../core/theme.dart';
import '../data/catalogo_repositorio.dart';
import '../data/models.dart';
import '../data/plantigia_api.dart';
import '../widgets/acoes.dart';
import '../widgets/comum.dart';
import 'planta_detalhe_tela.dart';

const _orgaos = <(String, String, IconData)>[
  ('auto', 'Automático', Icons.auto_awesome_rounded),
  ('leaf', 'Folha', Icons.eco_rounded),
  ('flower', 'Flor', Icons.local_florist_rounded),
  ('fruit', 'Fruto', Icons.apple),
  ('bark', 'Casca', Icons.park_rounded),
];

/// POST /identificar — foto da câmera ou galeria.
class IdentificarTela extends StatefulWidget {
  const IdentificarTela({super.key});

  @override
  State<IdentificarTela> createState() => _IdentificarTelaState();
}

class _IdentificarTelaState extends State<IdentificarTela> {
  String _orgao = 'auto';
  Uint8List? _imagem;
  bool _analisando = false;
  Identificacao? _resultado;
  Object? _erro;

  Future<void> _escolher(ImageSource fonte) async {
    try {
      final arquivo = await ImagePicker().pickImage(
        source: fonte,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (arquivo == null) return;
      final bytes = await arquivo.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 5 * 1024 * 1024) {
        mostrarMensagem(context, 'A imagem passou de 5 MB. Tente outra foto.', erro: true);
        return;
      }
      setState(() {
        _imagem = bytes;
        _resultado = null;
        _erro = null;
      });
      await _identificar();
    } catch (_) {
      if (mounted) {
        mostrarMensagem(context, 'Não foi possível abrir a câmera ou a galeria.', erro: true);
      }
    }
  }

  Future<void> _identificar() async {
    final bytes = _imagem;
    if (bytes == null) return;
    setState(() {
      _analisando = true;
      _erro = null;
    });
    try {
      final r = await context.read<PlantigiaApi>().identificar(bytes, organ: _orgao);
      if (!mounted) return;
      setState(() {
        _resultado = r;
        _analisando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e;
        _analisando = false;
      });
    }
  }

  void _limpar() => setState(() {
        _imagem = null;
        _resultado = null;
        _erro = null;
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Identificar planta'),
        actions: [
          if (_imagem != null)
            IconButton(
              tooltip: 'Nova foto',
              onPressed: _analisando ? null : _limpar,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          _AreaFoto(imagem: _imagem, analisando: _analisando),
          const SizedBox(height: 16),
          const Rotulo('Parte da planta na foto'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in _orgaos)
                ChoiceChip(
                  avatar: Icon(o.$3, size: 16, color: _orgao == o.$1 ? Cores.floresta : Cores.textoSec),
                  label: Text(o.$2),
                  selected: _orgao == o.$1,
                  showCheckmark: false,
                  onSelected: _analisando
                      ? null
                      : (_) {
                          setState(() => _orgao = o.$1);
                          if (_imagem != null) _identificar();
                        },
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _analisando ? null : () => _escolher(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: const Text('Câmera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _analisando ? null : () => _escolher(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Galeria'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ..._resultadoWidgets(),
        ],
      ),
    );
  }

  List<Widget> _resultadoWidgets() {
    final erro = _erro;
    if (erro != null) {
      String titulo = 'Não foi possível identificar';
      if (erro is ApiException && erro.code == 'PROVEDOR_INDISPONIVEL') {
        titulo = 'Identificação indisponível';
      } else if (erro is ApiException && erro.code == 'LIMITE_PROVEDOR') {
        titulo = 'Limite de consultas atingido';
      }
      return [
        Painel(
          cor: Cores.erroSuave,
          corBorda: Cores.erroSuave,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline_rounded, color: Cores.erro),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700, color: Cores.erro)),
                    const SizedBox(height: 4),
                    Text(mensagemDeErro(erro)),
                    const SizedBox(height: 8),
                    TextButton(onPressed: _identificar, child: const Text('Tentar novamente')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ];
    }

    final r = _resultado;
    if (r == null) {
      if (_imagem != null) return const [];
      return const [
        _Dicas(),
      ];
    }

    if (r.candidatos.isEmpty) {
      return [
        EstadoVazio(
          icone: Icons.image_search_rounded,
          titulo: 'Nenhuma planta reconhecida',
          mensagem: r.aviso ?? 'Tente uma foto mais próxima e bem iluminada de uma folha ou flor.',
        ),
      ];
    }

    return [
      Row(
        children: [
          const Expanded(child: TituloSecao('Resultados')),
          if (r.cache) const Etiqueta('do cache', icone: Icons.bolt_rounded),
        ],
      ),
      if (r.aviso != null) ...[
        BannerOffline(texto: r.aviso),
        const SizedBox(height: 10),
      ],
      for (var i = 0; i < r.candidatos.length; i++) ...[
        _CartaoCandidato(candidato: r.candidatos[i], principal: i == 0),
        const SizedBox(height: 10),
      ],
      Text(
        'Identificação feita por ${r.provedor.isEmpty ? 'provedor externo' : r.provedor}. '
        'Confira os dados antes de cuidar da planta.',
        style: const TextStyle(color: Cores.textoSec, fontSize: 12),
      ),
    ];
  }
}

class _AreaFoto extends StatelessWidget {
  const _AreaFoto({required this.imagem, required this.analisando});
  final Uint8List? imagem;
  final bool analisando;

  @override
  Widget build(BuildContext context) {
    final img = imagem;
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Container(
        decoration: BoxDecoration(
          color: Cores.painel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Cores.borda, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (img != null)
              Image.memory(img, fit: BoxFit.cover)
            else
              const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.center_focus_weak_rounded, size: 56, color: Cores.verde),
                  SizedBox(height: 10),
                  Text(
                    'Tire uma foto da planta',
                    style: TextStyle(fontWeight: FontWeight.w700, color: Cores.floresta, fontSize: 16),
                  ),
                  SizedBox(height: 4),
                  Text('JPEG ou PNG, até 5 MB', style: TextStyle(color: Cores.textoSec)),
                ],
              ),
            if (analisando)
              const ColoredBox(
                color: Color(0xB314532D),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Cores.limao),
                      SizedBox(height: 14),
                      Text(
                        'Analisando a imagem…',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Dicas extends StatelessWidget {
  const _Dicas();

  @override
  Widget build(BuildContext context) {
    const dicas = [
      (Icons.wb_sunny_rounded, 'Use boa iluminação, de preferência luz natural.'),
      (Icons.crop_free_rounded, 'Enquadre uma única folha, flor ou fruto, bem de perto.'),
      (Icons.blur_off_rounded, 'Evite fotos tremidas ou com muitas plantas ao fundo.'),
    ];
    return Painel(
      cor: Cores.painel,
      corBorda: Cores.painel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Rotulo('Dicas para uma boa foto'),
          const SizedBox(height: 12),
          for (final d in dicas) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(d.$1, size: 20, color: Cores.verde),
                const SizedBox(width: 10),
                Expanded(child: Text(d.$2)),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _CartaoCandidato extends StatelessWidget {
  const _CartaoCandidato({required this.candidato, required this.principal});
  final Candidato candidato;
  final bool principal;

  Future<void> _adicionar(BuildContext context) async {
    final id = candidato.plantaId;
    if (id == null) return;
    try {
      final r = await context.read<CatalogoRepositorio>().detalhe(id);
      if (!context.mounted) return;
      await adicionarAsMinhasPlantas(context, r.planta);
    } catch (e) {
      if (context.mounted) mostrarMensagem(context, mensagemDeErro(e), erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = candidato;
    final outrosNomes = c.nomesPopulares.where((n) => n.toLowerCase() != c.titulo.toLowerCase()).take(3);
    return Painel(
      corBorda: principal ? Cores.verde : Cores.borda,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (principal) ...[const Rotulo('Mais provável'), const SizedBox(height: 4)],
                    Text(
                      c.titulo,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Cores.floresta),
                    ),
                    Text(
                      c.nomeCientifico,
                      style: const TextStyle(fontStyle: FontStyle.italic, color: Cores.oliva),
                    ),
                  ],
                ),
              ),
              Text(
                percentual(c.confianca),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Cores.verde),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: c.confianca, minHeight: 6),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (c.familia != null) Etiqueta('Família ${c.familia}'),
              if (c.genero != null) Etiqueta('Gênero ${c.genero}'),
              for (final n in outrosNomes) Etiqueta(n),
            ],
          ),
          const SizedBox(height: 12),
          if (c.noCatalogo)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => PlantaDetalheTela(plantaId: c.plantaId!)),
                    ),
                    child: const Text('Ver ficha'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                    onPressed: () => _adicionar(context),
                    child: const Text('Adicionar'),
                  ),
                ),
              ],
            )
          else
            const Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: Cores.textoSec),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Espécie ainda não cadastrada no catálogo Plantigia.',
                    style: TextStyle(color: Cores.textoSec, fontSize: 13),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
