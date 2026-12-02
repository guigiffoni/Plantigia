import 'package:flutter/material.dart';

import '../../core/theme.dart';

class LogoPlantigia extends StatelessWidget {
  const LogoPlantigia({super.key, this.tamanho = 64});
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Cores.limao, width: 2.5),
        color: const Color(0x2284CC16),
      ),
      child: Icon(Icons.eco_rounded, color: Cores.limao, size: tamanho * 0.52),
    );
  }
}

/// Cabeçalho verde-floresta das telas de entrada.
class CabecalhoMarca extends StatelessWidget {
  const CabecalhoMarca({super.key, required this.titulo, required this.subtitulo, this.voltar = false});

  final String titulo;
  final String subtitulo;
  final bool voltar;

  @override
  Widget build(BuildContext context) {
    final topo = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, topo + 20, 24, 36),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Cores.floresta, Cores.florestaMedia],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (voltar)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: IconButton(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back_rounded, color: Cores.claro1),
                style: IconButton.styleFrom(backgroundColor: const Color(0x22FFFFFF)),
              ),
            ),
          Row(
            children: [
              const LogoPlantigia(tamanho: 48),
              const SizedBox(width: 12),
              Text(
                'Plantigia',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text(
            titulo,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(subtitulo, style: const TextStyle(color: Cores.claro2, fontSize: 15, height: 1.4)),
        ],
      ),
    );
  }
}
