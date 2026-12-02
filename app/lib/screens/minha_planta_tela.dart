import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../core/formato.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/plantigia_api.dart';
import '../state/eventos.dart';
import '../state/localizacao.dart';
import '../widgets/acoes.dart';
import '../widgets/comum.dart';
import '../widgets/grafico_umidade.dart';
import 'planta_detalhe_tela.dart';

enum _Periodo { dia, semana, mes, tudo }

extension on _Periodo {
  String get rotulo => switch (this) {
        _Periodo.dia => '24 h',
        _Periodo.semana => '7 dias',
        _Periodo.mes => '30 dias',
        _Periodo.tudo => 'Tudo',
      };

  DateTime? get inicio => switch (this) {
        _Periodo.dia => DateTime.now().subtract(const Duration(hours: 24)),
        _Periodo.semana => DateTime.now().subtract(const Duration(days: 7)),
        _Periodo.mes => DateTime.now().subtract(const Duration(days: 30)),
        _Periodo.tudo => null,
      };
}

/// Planta do usuário: recomendação de rega, histórico dos sensores e leitura manual.
class MinhaPlantaTela extends StatefulWidget {
  const MinhaPlantaTela({super.key, required this.minha});
  final MinhaPlanta minha;

  @override
  State<MinhaPlantaTela> createState() => _MinhaPlantaTelaState();
}

class _MinhaPlantaTelaState extends State<MinhaPlantaTela> {
  late final PlantigiaApi _api;
  late final LocalizacaoService _localizacao;
  late final Eventos _eventos;

  Recomendacao? _rec;
  Object? _erroRec;
  bool _carregandoRec = true;

  List<Leitura>? _leituras;
  Object? _erroLeituras;
  _Periodo _periodo = _Periodo.semana;

  int get _plantaId => widget.minha.planta.id;

  @override
  void initState() {
    super.initState();
    _api = context.read<PlantigiaApi>();
    _localizacao = context.read<LocalizacaoService>();
    _eventos = context.read<Eventos>();
    _carregar();
  }

  Future<void> _carregar() => Future.wait([_carregarRecomendacao(), _carregarLeituras()]);

  Future<void> _carregarRecomendacao() async {
    setState(() {
      _carregandoRec = true;
      _erroRec = null;
    });
    try {
      final c = await _localizacao.obter();
      final rec = await _api.recomendacao(_plantaId, lat: c.lat, lon: c.lon);
      if (!mounted) return;
      setState(() {
        _rec = rec;
        _carregandoRec = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erroRec = e;
        _carregandoRec = false;
      });
    }
  }

  Future<void> _carregarLeituras() async {
    setState(() => _erroLeituras = null);
    try {
      final l = await _api.leituras(_plantaId, de: _periodo.inicio, limite: 200);
      if (mounted) setState(() => _leituras = l);
    } catch (e) {
      if (mounted) setState(() => _erroLeituras = e);
    }
  }

  Future<void> _registrarLeitura() async {
    final ok = await registrarLeituraManual(context, plantaId: _plantaId);
    if (ok && mounted) _carregar();
  }

  Future<void> _remover() async {
    final ok = await confirmar(
      context,
      titulo: 'Remover “${widget.minha.apelido}”?',
      mensagem: 'A planta sai da sua lista. As leituras dos sensores continuam guardadas.',
      textoConfirmar: 'Remover',
      perigo: true,
    );
    if (!ok || !mounted) return;
    try {
      await _api.removerMinhaPlanta(widget.minha.id);
      if (!mounted) return;
      _eventos.minhasPlantasMudaram();
      mostrarMensagem(context, '“${widget.minha.apelido}” foi removida.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) mostrarMensagem(context, mensagemDeErro(e), erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.minha;
    final leituras = _leituras;
    final ultima = (leituras != null && leituras.isNotEmpty)
        ? (List.of(leituras)..sort((a, b) => b.medidoEm.compareTo(a.medidoEm))).first
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(m.apelido),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'ficha') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlantaDetalheTela(plantaId: m.planta.id, previa: m.planta),
                  ),
                );
              } else if (v == 'remover') {
                _remover();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'ficha', child: Text('Ver ficha da espécie')),
              PopupMenuItem(
                value: 'remover',
                child: Text('Remover das minhas plantas', style: TextStyle(color: Cores.erro)),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _registrarLeitura,
        icon: const Icon(Icons.add_chart_rounded),
        label: const Text('Leitura'),
      ),
      body: RefreshIndicator(
        color: Cores.verde,
        onRefresh: _carregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
          children: [
            Row(
              children: [
                ImagemPlanta(plantaId: m.planta.id, temImagem: m.planta.temImagem, tamanho: 72, raio: 18),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.planta.nomePopular, style: Theme.of(context).textTheme.titleLarge),
                      Text(
                        m.planta.nomeCientifico,
                        style: const TextStyle(fontStyle: FontStyle.italic, color: Cores.oliva),
                      ),
                      if (m.criadoEm != null)
                        Text(
                          'Na sua coleção desde ${dataCurta(m.criadoEm!)}',
                          style: const TextStyle(color: Cores.textoSec, fontSize: 12),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _CartaoRecomendacao(
              rec: _rec,
              carregando: _carregandoRec,
              erro: _erroRec,
              onTentar: _carregarRecomendacao,
            ),
            const SizedBox(height: 8),
            const TituloSecao('Última leitura'),
            if (ultima == null)
              Text(
                leituras == null ? 'Carregando…' : 'Nenhuma leitura neste período.',
                style: const TextStyle(color: Cores.textoSec),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: Metrica(
                      icone: Icons.grass_rounded,
                      rotulo: 'Solo',
                      valor: ultima.umidadeSolo == null ? '—' : '${numero(ultima.umidadeSolo!, casas: 0)}%',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Metrica(
                      icone: Icons.thermostat_rounded,
                      rotulo: 'Temperatura',
                      valor: ultima.temperatura == null ? '—' : '${numero(ultima.temperatura!)}°C',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Metrica(
                      icone: Icons.water_rounded,
                      rotulo: 'Ar',
                      valor: ultima.umidadeAr == null ? '—' : '${numero(ultima.umidadeAr!, casas: 0)}%',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Medida ${relativo(ultima.medidoEm)} · ${dataHora(ultima.medidoEm)}',
                style: const TextStyle(color: Cores.textoSec, fontSize: 12),
              ),
            ],
            const SizedBox(height: 8),
            const TituloSecao('Umidade do solo'),
            Wrap(
              spacing: 8,
              children: [
                for (final p in _Periodo.values)
                  ChoiceChip(
                    label: Text(p.rotulo),
                    selected: _periodo == p,
                    onSelected: (_) {
                      setState(() => _periodo = p);
                      _carregarLeituras();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Painel(
              padding: const EdgeInsets.fromLTRB(8, 16, 12, 8),
              child: _erroLeituras != null
                  ? EstadoErro(erro: _erroLeituras!, onTentar: _carregarLeituras)
                  : leituras == null
                      ? const SizedBox(height: 160, child: Carregando())
                      : GraficoUmidade(
                          leituras: leituras,
                          faixaMin: _rec?.faixaMin ?? m.planta.umidadeSoloMin,
                          faixaMax: _rec?.faixaMax ?? m.planta.umidadeSoloMax,
                        ),
            ),
            if ((_rec?.faixaMin ?? m.planta.umidadeSoloMin) != null) ...[
              const SizedBox(height: 6),
              const Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 10,
                    child: DecoratedBox(decoration: BoxDecoration(color: Cores.painel)),
                  ),
                  SizedBox(width: 6),
                  Text('Faixa ideal da espécie', style: TextStyle(fontSize: 12, color: Cores.textoSec)),
                ],
              ),
            ],
            if (leituras != null && leituras.isNotEmpty) ...[
              const SizedBox(height: 8),
              const TituloSecao('Histórico'),
              Painel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < leituras.length && i < 30; i++) ...[
                      if (i > 0) const Divider(),
                      _LinhaLeitura(leituras[i]),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LinhaLeitura extends StatelessWidget {
  const _LinhaLeitura(this.leitura);
  final Leitura leitura;

  @override
  Widget build(BuildContext context) {
    final l = leitura;
    String v(double? x, String sufixo, {int casas = 0}) => x == null ? '—' : '${numero(x, casas: casas)}$sufixo';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(diaHora(l.medidoEm), style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(flex: 2, child: Text(v(l.umidadeSolo, '%'), textAlign: TextAlign.right)),
          Expanded(flex: 2, child: Text(v(l.temperatura, '°', casas: 1), textAlign: TextAlign.right)),
          Expanded(
            flex: 2,
            child: Text(
              v(l.umidadeAr, '%'),
              textAlign: TextAlign.right,
              style: const TextStyle(color: Cores.textoSec),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartaoRecomendacao extends StatelessWidget {
  const _CartaoRecomendacao({
    required this.rec,
    required this.carregando,
    required this.erro,
    required this.onTentar,
  });

  final Recomendacao? rec;
  final bool carregando;
  final Object? erro;
  final VoidCallback onTentar;

  @override
  Widget build(BuildContext context) {
    final r = rec;
    if (r == null) {
      return Painel(
        child: carregando
            ? const SizedBox(height: 120, child: Carregando())
            : EstadoErro(erro: erro ?? 'erro', onTentar: onTentar),
      );
    }

    final info = infoAcao(r.acao);
    final escuro = r.acao == AcaoRega.regar;
    final corTexto = escuro ? Colors.white : Cores.floresta;
    final corSec = escuro ? Cores.claro1 : Cores.textoSec;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: escuro
            ? const LinearGradient(
                colors: [Cores.floresta, Cores.verde],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: escuro ? null : info.fundo,
        borderRadius: BorderRadius.circular(20),
        border: escuro ? null : Border.all(color: Cores.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: escuro ? const Color(0x2284CC16) : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: escuro ? Cores.limao : Cores.borda, width: 2),
                ),
                child: Icon(info.icone, color: escuro ? Cores.limao : info.frente),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Rotulo('Recomendação', cor: escuro ? Cores.limao : Cores.verde),
                    const SizedBox(height: 2),
                    Text(
                      info.titulo,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: corTexto),
                    ),
                  ],
                ),
              ),
              if (carregando)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: escuro ? Cores.limao : Cores.verde),
                ),
            ],
          ),
          if (r.motivos.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (final motivo in r.motivos)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: escuro ? Cores.limao : Cores.verde,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(motivo, style: TextStyle(color: corTexto))),
                  ],
                ),
              ),
          ],
          if (r.umidadeSoloAtual != null || r.faixaMin != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  r.umidadeSoloAtual == null ? 'Solo: sem leitura' : 'Solo agora: ${numero(r.umidadeSoloAtual!, casas: 0)}%',
                  style: TextStyle(color: corTexto, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                if (r.faixaMin != null && r.faixaMax != null)
                  Text(
                    'ideal ${r.faixaMin!.round()}–${r.faixaMax!.round()}%',
                    style: TextStyle(color: corSec, fontSize: 12),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            BarraUmidade(atual: r.umidadeSoloAtual, min: r.faixaMin, max: r.faixaMax, escuro: escuro),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              if (r.probabilidadeChuvaMax24h != null)
                _InfoPequena(Icons.umbrella_rounded, 'Chuva 24h: ${percentual(r.probabilidadeChuvaMax24h!)}', corSec),
              if (r.temperaturaClima != null)
                _InfoPequena(Icons.thermostat_rounded, 'Agora: ${r.temperaturaClima!.round()}°C', corSec),
              if (r.ultimaLeituraEm != null)
                _InfoPequena(Icons.sensors_rounded, 'Leitura ${relativo(r.ultimaLeituraEm!)}', corSec),
            ],
          ),
          if (r.avisoClima != null) ...[
            const SizedBox(height: 8),
            Text('Clima: ${r.avisoClima}', style: TextStyle(color: corSec, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

class _InfoPequena extends StatelessWidget {
  const _InfoPequena(this.icone, this.texto, this.cor);
  final IconData icone;
  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 15, color: cor),
        const SizedBox(width: 4),
        Text(texto, style: TextStyle(color: cor, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
