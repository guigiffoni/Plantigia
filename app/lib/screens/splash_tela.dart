import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'auth/cabecalho_marca.dart';

class SplashTela extends StatelessWidget {
  const SplashTela({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Cores.floresta,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LogoPlantigia(tamanho: 96),
            SizedBox(height: 20),
            Text(
              'Plantigia',
              style: TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 6),
            Text('Cuidado de plantas, do clima ao solo', style: TextStyle(color: Cores.claro2)),
            SizedBox(height: 36),
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: Cores.limao),
            ),
          ],
        ),
      ),
    );
  }
}
