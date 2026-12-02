import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../core/formato.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/plantigia_api.dart';
import '../state/auth_controller.dart';
import '../state/eventos.dart';
import '../state/localizacao.dart';
import '../widgets/comum.dart';
import 'dispositivos_tela.dart';
import 'minha_planta_tela.dart';

class _ItemPainel {
  const _ItemPainel(this.minha, this.recomendacao);
  final MinhaPlanta minha;
  final Recomendacao? recomendacao;
}

class InicioTela extends StatefulWidget {
  const InicioTela({super.key, required this.onIrPara});
  final ValueChanged<int> onIrPara;

  @override
  State<InicioTela> createState() => _InicioTelaState();
}

class _InicioTelaState extends State<InicioTela> {
  late final Eventos _eventos;
  late final PlantigiaApi _api;
  late final LocalizacaoService _localizacao;

  Coordenadas? _coord;
  Clima? _clima;
  Object? _erroClima;
  bool _carregandoClima = true;

  List<_ItemPainel>? _itens;
  Object? _erroPlantas;

  @override
  void initState() {
    super.initState();
    _api = context.read<PlantigiaApi>();
    _localizacao = context.read<LocalizacaoService>();
    _eventos = context.read<Eventos>()..addListener(_carregarPlantas);
    _carregar();
  }

  @override
  void dispose() {
    _eventos.removeListener(_carregarPlantas);
    super.dispose();
  }

  Future<void> _carregar() => Future.wait([_carregarClima(), _carregarPlantas()]);

  Future<void> _carregarClima() async {
    setState(() {
      _carregandoClima = true;
      _erroClima = null;
    });
    try {
      final c = await _localizacao.obter();
      final clima = await _api.clima(c.lat, c.lon);
      if (!mounted) return;
      setState(() {
        _coord = c;
        _clima = clima;
        _carregandoClima = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erroClima = e;
        _carregandoClima = false;
      });
    }
  }

  Future<Recomendacao?> _recomendacao(int plantaId, Coordenadas c) async {
    try {
      return await _api.recomendacao(plantaId, lat: c.lat, lon: c.lon);
    } catch (_) {
      return null;
    }
  }

  Future<void> _carregarPlantas() async {
    setState(() => _erroPlantas = null);
    try {
      final minhas = await _api.minhasPlantas();
      final c = await _localizacao.obter();
      // Uma recomendação por espécie (várias plantas podem ser da mesma espécie).
      final ids = minhas.map((m) => m.planta.id).toSet().toList();
      final recs = await Future.wait(ids.map((id) => _recomendacao(id, c)));
      final porEspecie = <int, Recomendacao?>{for (var i = 0; i < ids.length; i++) ids[i]: recs[i]};
      if (!mounted) return;
      setState(() {
        _itens = [for (final m in minhas) _ItemPainel(m, porEspecie[m.planta.id])];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _erroPlantas = e);
    }
  }

  String _saudacao() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Bom dia';
    if (h < 18) return 'Boa tarde';
    return 'Boa noite';
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<AuthController>().usuario;
    final itens = _itens;
    final precisamRega = itens?.where((i) => i.recomendacao?.acao == AcaoRega.regar).length ?? 0;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: Cores.verde,
          onRefresh: () async {
            await _localizacao.obter(forcar: true);
            await _carregar();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              Text(
                '${_saudacao()}${usuario == null ? '' : ', ${usuario.primeiroNome}'}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                capitalizar(dataLonga(DateTime.now())),
                style: const TextStyle(color: Cores.textoSec),
              ),
              const SizedBox(height: 18),
              _CartaoClima(
                clima: _clima,
                carregando: _carregandoClima,
                erro: _erroClima,
                aproximada: _coord?.aproximada ?? false,
                onTentar: _carregarClima,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _Atalho(
                      icone: Icons.photo_camera_rounded,
                      texto: 'Identificar',
                      onTap: () => widget.onIrPara(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Atalho(
                      icone: Icons.menu_book_rounded,
                      texto: 'Catálogo',
                      onTap: () => widget.onIrPara(1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Atalho(
                      icone: Icons.sensors_rounded,
                      texto: 'Sensores',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DispositivosTela()),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TituloSecao(
                'Suas plantas hoje',
                acao: (itens?.isNotEmpty ?? false) ? 'Ver todas' : null,
                onAcao: () => widget.onIrPara(3),
              ),
              if (itens != null && itens.isNotEmpty) ...[
                _ResumoRega(total: itens.length, regar: precisamRega),
                const SizedBox(height: 12),
              ],
              if (_erroPlantas != null && itens == null)
                EstadoErro(erro: _erroPlantas!, onTentar: _carregarPlantas)
              else if (itens == null)
                const Carregando()
              else if (itens.isEmpty)
                Painel(
                  child: EstadoVazio(
                    icone: Icons.yard_rounded,
                    titulo: 'Nenhuma planta ainda',
                    mensagem: 'Adicione plantas do catálogo ou identifique uma pela câmera.',
                    acao: FilledButton.icon(
                      onPressed: () => widget.onIrPara(1),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Explorar catálogo'),
                    ),
                  ),
                )
              else
                for (final item in itens) ...[
                  _CartaoPlantaHoje(item: item),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Atalho extends StatelessWidget {
  const _Atalho({required this.icone, required this.texto, required this.onTap});
  final IconData icone;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Painel(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(color: Cores.painel, shape: BoxShape.circle),
            child: Icon(icone, color: Cores.verde, size: 22),
          ),
          const SizedBox(height: 8),
          Text(texto, style: const TextStyle(fontWeight: FontWeight.w600, color: Cores.floresta, fontSize: 13)),
        ],
      ),
    );
  }
}

class _ResumoRega extends StatelessWidget {
  const _ResumoRega({required this.total, required this.regar});
  final int total;
  final int regar;

  @override
  Widget build(BuildContext context) {
    final texto = regar == 0
        ? 'Nenhuma das suas $total plantas precisa de rega agora.'
        : regar == 1
            ? '1 de $total plantas precisa de rega.'
            : '$regar de $total plantas precisam de rega.';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: regar == 0 ? Cores.painel : Cores.limaoSuave,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            regar == 0 ? Icons.check_circle_rounded : Icons.water_drop_rounded,
            color: regar == 0 ? Cores.verde : Cores.oliva,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(
                color: regar == 0 ? Cores.floresta : Cores.oliva,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartaoPlantaHoje extends StatelessWidget {
  const _CartaoPlantaHoje({required this.item});
  final _ItemPainel item;

  @override
  Widget build(BuildContext context) {
    final rec = item.recomendacao;
    final planta = item.minha.planta;
    return Painel(
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MinhaPlantaTela(minha: item.minha)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ImagemPlanta(plantaId: planta.id, temImagem: planta.temImagem, tamanho: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.minha.apelido,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Cores.floresta),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SeloAcao(rec?.acao ?? AcaoRega.semDados),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  planta.nomePopular,
                  style: const TextStyle(color: Cores.textoSec, fontSize: 13),
                ),
                if (rec != null && rec.motivos.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    rec.motivos.first,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
                if (rec != null && rec.umidadeSoloAtual != null) ...[
                  const SizedBox(height: 8),
                  BarraUmidade(atual: rec.umidadeSoloAtual, min: rec.faixaMin, max: rec.faixaMax),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartaoClima extends StatelessWidget {
  const _CartaoClima({
    required this.clima,
    required this.carregando,
    required this.erro,
    required this.aproximada,
    required this.onTentar,
  });

  final Clima? clima;
  final bool carregando;
  final Object? erro;
  final bool aproximada;
  final VoidCallback onTentar;

  @override
  Widget build(BuildContext context) {
    final c = clima;
    Widget conteudo;
    if (c == null && carregando) {
      conteudo = const SizedBox(
        height: 150,
        child: Center(child: CircularProgressIndicator(color: Cores.limao)),
      );
    } else if (c == null) {
      final provedor = erro is ApiException && (erro as ApiException).code == 'PROVEDOR_INDISPONIVEL';
      conteudo = Row(
        children: [
          const Icon(Icons.cloud_off_rounded, color: Cores.claro2, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Clima indisponível',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 4),
                Text(
                  provedor
                      ? 'O provedor de clima não está configurado no servidor.'
                      : mensagemDeErro(erro ?? 'erro'),
                  style: const TextStyle(color: Cores.claro2, fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onTentar,
            icon: const Icon(Icons.refresh_rounded, color: Cores.limao),
          ),
        ],
      );
    } else {
      final a = c.atual;
      final local = [c.nomeLocal, c.pais].whereType<String>().join(', ');
      conteudo = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.place_rounded, size: 16, color: Cores.limao),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  local.isEmpty ? 'Sua região' : local,
                  style: const TextStyle(color: Cores.claro1, fontWeight: FontWeight.w600),
                ),
              ),
              if (aproximada)
                const Text('localização aproximada', style: TextStyle(color: Cores.claro2, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                a.temperatura == null ? '--' : '${a.temperatura!.round()}°',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 56,
                  fontWeight: FontWeight.w300,
                  height: 1,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      capitalizar(a.descricao ?? ''),
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    if (a.sensacaoTermica != null)
                      Text(
                        'Sensação de ${a.sensacaoTermica!.round()}°',
                        style: const TextStyle(color: Cores.claro2, fontSize: 13),
                      ),
                  ],
                ),
              ),
              Icon(iconeClima(a.icone), color: Cores.limao, size: 48),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _DadoClima(Icons.water_drop_outlined, 'Umidade', a.umidade == null ? '--' : '${a.umidade!.round()}%'),
              _DadoClima(Icons.air_rounded, 'Vento', a.ventoMs == null ? '--' : '${numero(a.ventoMs! * 3.6, casas: 0)} km/h'),
              _DadoClima(
                Icons.umbrella_rounded,
                'Chuva 24h',
                c.probabilidadeChuvaMax24h == null ? '--' : percentual(c.probabilidadeChuvaMax24h!),
              ),
            ],
          ),
          if (c.proximas.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(color: Color(0x33D3EBDA)),
            const SizedBox(height: 12),
            SizedBox(
              height: 86,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: c.proximas.length > 8 ? 8 : c.proximas.length,
                separatorBuilder: (_, __) => const SizedBox(width: 18),
                itemBuilder: (_, i) {
                  final p = c.proximas[i];
                  return Column(
                    children: [
                      Text(hora(p.em), style: const TextStyle(color: Cores.claro2, fontSize: 12)),
                      const SizedBox(height: 6),
                      Icon(iconeClima(p.icone), color: Cores.claro1, size: 22),
                      const SizedBox(height: 6),
                      Text(
                        p.temperatura == null ? '--' : '${p.temperatura!.round()}°',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                      if (p.probabilidadeChuva != null && p.probabilidadeChuva! > 0)
                        Text(
                          percentual(p.probabilidadeChuva!),
                          style: const TextStyle(color: Cores.limao, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Cores.floresta, Cores.florestaMedia],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: conteudo,
    );
  }
}

class _DadoClima extends StatelessWidget {
  const _DadoClima(this.icone, this.rotulo, this.valor);
  final IconData icone;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(icone, color: Cores.limao, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(valor, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                Text(rotulo, style: const TextStyle(color: Cores.claro2, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
