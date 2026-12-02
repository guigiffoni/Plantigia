import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../core/theme.dart';
import '../data/models.dart';

/// Cartão padrão: branco, borda verde-clara, cantos 16.
class Painel extends StatelessWidget {
  const Painel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.cor = Colors.white,
    this.corBorda = Cores.borda,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color cor;
  final Color corBorda;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: corBorda),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class TituloSecao extends StatelessWidget {
  const TituloSecao(this.texto, {super.key, this.acao, this.onAcao});

  final String texto;
  final String? acao;
  final VoidCallback? onAcao;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              texto,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Cores.floresta,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          if (acao != null)
            TextButton(onPressed: onAcao, child: Text(acao!)),
        ],
      ),
    );
  }
}

/// Rótulo pequeno em verde médio (padrão "eyebrow").
class Rotulo extends StatelessWidget {
  const Rotulo(this.texto, {super.key, this.cor = Cores.verde});
  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Text(
        texto.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w700,
          color: cor,
        ),
      );
}

class Carregando extends StatelessWidget {
  const Carregando({super.key, this.mensagem});
  final String? mensagem;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (mensagem != null) ...[
              const SizedBox(height: 16),
              Text(mensagem!, style: const TextStyle(color: Cores.textoSec)),
            ],
          ],
        ),
      ),
    );
  }
}

class EstadoVazio extends StatelessWidget {
  const EstadoVazio({
    super.key,
    required this.icone,
    required this.titulo,
    this.mensagem,
    this.acao,
  });

  final IconData icone;
  final String titulo;
  final String? mensagem;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(color: Cores.painel, shape: BoxShape.circle),
              child: Icon(icone, size: 40, color: Cores.verde),
            ),
            const SizedBox(height: 18),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Cores.floresta),
            ),
            if (mensagem != null) ...[
              const SizedBox(height: 8),
              Text(
                mensagem!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Cores.textoSec),
              ),
            ],
            if (acao != null) ...[const SizedBox(height: 20), acao!],
          ],
        ),
      ),
    );
  }
}

class EstadoErro extends StatelessWidget {
  const EstadoErro({super.key, required this.erro, this.onTentar});

  final Object erro;
  final VoidCallback? onTentar;

  @override
  Widget build(BuildContext context) {
    final semRede = erro is ApiException && (erro as ApiException).semRede;
    return EstadoVazio(
      icone: semRede ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
      titulo: semRede ? 'Sem conexão' : 'Não foi possível carregar',
      mensagem: mensagemDeErro(erro),
      acao: onTentar == null
          ? null
          : OutlinedButton.icon(
              onPressed: onTentar,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar novamente'),
            ),
    );
  }
}

class BannerOffline extends StatelessWidget {
  const BannerOffline({super.key, this.texto});
  final String? texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Cores.limaoSuave,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD9EDB8)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 18, color: Cores.oliva),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto ?? 'Modo offline — mostrando dados salvos no aparelho.',
              style: const TextStyle(color: Cores.oliva, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Imagem da planta vinda de GET /plantas/:id/imagem, com marcador quando não há.
class ImagemPlanta extends StatelessWidget {
  const ImagemPlanta({
    super.key,
    required this.plantaId,
    this.temImagem,
    this.tamanho = 56,
    this.raio = 14,
    this.versao = 0,
    this.largura,
    this.altura,
  });

  final int plantaId;
  final bool? temImagem;
  final double tamanho;
  final double raio;
  final int versao;
  final double? largura;
  final double? altura;

  @override
  Widget build(BuildContext context) {
    final w = largura ?? tamanho;
    final h = altura ?? tamanho;
    final menor = h < w ? h : w;
    final marcador = Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: Cores.painel,
        borderRadius: BorderRadius.circular(raio),
      ),
      child: Icon(
        Icons.eco_rounded,
        color: Cores.verde,
        size: menor.isFinite ? menor * 0.45 : 72,
      ),
    );
    if (temImagem == false || plantaId <= 0) return marcador;
    final url = context.read<ApiClient>().urlImagem(plantaId, versao: versao);
    return ClipRRect(
      borderRadius: BorderRadius.circular(raio),
      child: Image.network(
        url,
        width: w,
        height: h,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => marcador,
        loadingBuilder: (_, child, progresso) => progresso == null ? child : marcador,
      ),
    );
  }
}

// ───────────────────────── Recomendação ─────────────────────────

class InfoAcao {
  const InfoAcao(this.titulo, this.curto, this.icone, this.fundo, this.frente);
  final String titulo;
  final String curto;
  final IconData icone;
  final Color fundo;
  final Color frente;
}

InfoAcao infoAcao(AcaoRega acao) {
  switch (acao) {
    case AcaoRega.regar:
      return const InfoAcao('Regar agora', 'Regar', Icons.water_drop_rounded, Cores.verde, Colors.white);
    case AcaoRega.manter:
      return const InfoAcao('Umidade adequada', 'Tudo certo', Icons.check_circle_rounded, Cores.painel, Cores.floresta);
    case AcaoRega.esperar:
      return const InfoAcao('Aguarde a chuva', 'Esperar', Icons.umbrella_rounded, Cores.limaoSuave, Cores.oliva);
    case AcaoRega.semDados:
      return const InfoAcao('Sem leituras recentes', 'Sem dados', Icons.sensors_off_rounded, Color(0xFFF1F4F2), Cores.textoSec);
  }
}

class SeloAcao extends StatelessWidget {
  const SeloAcao(this.acao, {super.key});
  final AcaoRega acao;

  @override
  Widget build(BuildContext context) {
    final i = infoAcao(acao);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: i.fundo, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(i.icone, size: 14, color: i.frente),
          const SizedBox(width: 5),
          Text(i.curto, style: TextStyle(color: i.frente, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Barra 0–100% com a faixa ideal destacada e o marcador do valor atual.
class BarraUmidade extends StatelessWidget {
  const BarraUmidade({super.key, this.atual, this.min, this.max, this.escuro = false});

  final double? atual;
  final double? min;
  final double? max;
  final bool escuro;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        double pos(double v) => (v.clamp(0, 100) / 100) * w;
        return SizedBox(
          height: 22,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 7,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: escuro ? const Color(0x33FFFFFF) : Cores.painel,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              if (min != null && max != null)
                Positioned(
                  left: pos(min!),
                  width: (pos(max!) - pos(min!)).clamp(0, w).toDouble(),
                  top: 7,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: escuro ? Cores.limao : Cores.claro2,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              if (atual != null)
                Positioned(
                  left: (pos(atual!) - 7).clamp(-2, w - 12).toDouble(),
                  top: 4,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: escuro ? Cores.limao : Cores.floresta, width: 3),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class Metrica extends StatelessWidget {
  const Metrica({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.valor,
  });

  final IconData icone;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Cores.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 20, color: Cores.verde),
          const SizedBox(height: 8),
          Text(
            valor,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Cores.floresta),
          ),
          const SizedBox(height: 2),
          Text(rotulo, style: const TextStyle(fontSize: 12, color: Cores.textoSec)),
        ],
      ),
    );
  }
}

class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key, this.icone});
  final String texto;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: Cores.painel, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 13, color: Cores.oliva),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              texto,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Cores.oliva, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Clima ─────────────────────────

IconData iconeClima(String? codigo) {
  if (codigo == null || codigo.length < 2) return Icons.cloud_rounded;
  final noite = codigo.endsWith('n');
  switch (codigo.substring(0, 2)) {
    case '01':
      return noite ? Icons.nightlight_round : Icons.wb_sunny_rounded;
    case '02':
      return noite ? Icons.nights_stay_rounded : Icons.wb_cloudy_rounded;
    case '03':
    case '04':
      return Icons.cloud_rounded;
    case '09':
    case '10':
      return Icons.grain_rounded;
    case '11':
      return Icons.thunderstorm_rounded;
    case '13':
      return Icons.ac_unit_rounded;
    case '50':
      return Icons.dehaze_rounded;
    default:
      return Icons.cloud_rounded;
  }
}

// ───────────────────────── Formulários e diálogos ─────────────────────────

InputDecoration decoracaoCampo(
  String rotulo, {
  String? dica,
  IconData? icone,
  String? erro,
  Widget? sufixo,
  String? textoAjuda,
}) {
  OutlineInputBorder borda(Color cor, [double largura = 1.2]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: cor, width: largura),
      );
  return InputDecoration(
    labelText: rotulo,
    hintText: dica,
    errorText: erro,
    helperText: textoAjuda,
    helperMaxLines: 2,
    errorMaxLines: 3,
    prefixIcon: icone == null ? null : Icon(icone, color: Cores.textoSec),
    suffixIcon: sufixo,
    filled: true,
    fillColor: Colors.white,
    labelStyle: const TextStyle(color: Cores.textoSec),
    floatingLabelStyle: const TextStyle(color: Cores.verde, fontWeight: FontWeight.w600),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: borda(Cores.borda),
    enabledBorder: borda(Cores.borda),
    focusedBorder: borda(Cores.verde, 2),
    errorBorder: borda(Cores.erro),
    focusedErrorBorder: borda(Cores.erro, 2),
  );
}

void mostrarMensagem(BuildContext context, String texto, {bool erro = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: erro ? Cores.erro : Cores.floresta,
      ),
    );
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  String textoConfirmar = 'Confirmar',
  bool perigo = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(
          style: perigo
              ? FilledButton.styleFrom(backgroundColor: Cores.erro, minimumSize: const Size(0, 44))
              : FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(textoConfirmar),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Alça e título padrão de bottom sheets.
class CabecalhoSheet extends StatelessWidget {
  const CabecalhoSheet(this.titulo, {super.key, this.subtitulo});
  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(color: Cores.borda, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        Text(titulo, style: Theme.of(context).textTheme.titleLarge),
        if (subtitulo != null) ...[
          const SizedBox(height: 4),
          Text(subtitulo!, style: const TextStyle(color: Cores.textoSec)),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}
