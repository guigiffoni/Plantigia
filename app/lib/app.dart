import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/navegacao.dart';
import 'core/theme.dart';
import 'screens/auth/login_tela.dart';
import 'screens/shell_tela.dart';
import 'screens/splash_tela.dart';
import 'state/auth_controller.dart';

class PlantigiaApp extends StatelessWidget {
  const PlantigiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Plantigia',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: temaPlantigia(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const _Raiz(),
    );
  }
}

/// Decide entre splash, login e app conforme o estado da sessão.
class _Raiz extends StatelessWidget {
  const _Raiz();

  @override
  Widget build(BuildContext context) {
    final estado = context.select<AuthController, EstadoAuth>((a) => a.estado);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: switch (estado) {
        EstadoAuth.carregando => const SplashTela(key: ValueKey('splash')),
        EstadoAuth.deslogado => const LoginTela(key: ValueKey('login')),
        EstadoAuth.logado => const ShellTela(key: ValueKey('app')),
      },
    );
  }
}
