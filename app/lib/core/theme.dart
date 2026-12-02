import 'package:flutter/material.dart';

/// Paleta Plantigia.
class Cores {
  Cores._();

  static const floresta = Color(0xFF14532D); // títulos, fundos escuros, cabeçalhos
  static const verde = Color(0xFF1F8A4C); // rótulos, números, destaques
  static const limao = Color(0xFF84CC16); // traços e detalhes sobre fundo escuro
  static const oliva = Color(0xFF4D7C0F); // texto de destaque sobre fundo claro

  static const fundo = Color(0xFFF7FBF8);
  static const painel = Color(0xFFE3F0E5);
  static const texto = Color(0xFF1F2D24);
  static const textoSec = Color(0xFF4B5F52);
  static const borda = Color(0xFFD5E6D9);
  static const claro1 = Color(0xFFD3EBDA); // texto claro sobre fundo escuro
  static const claro2 = Color(0xFFA9CDB4); // texto claro secundário sobre fundo escuro

  static const limaoSuave = Color(0xFFF0F8E2);
  static const verdeSuave = Color(0x221F8A4C);
  static const erro = Color(0xFFB42318);
  static const erroSuave = Color(0xFFFDECEA);
  static const florestaMedia = Color(0xFF1B6B3A);
}

ThemeData temaPlantigia() {
  final esquema = ColorScheme.fromSeed(
    seedColor: Cores.verde,
    brightness: Brightness.light,
  ).copyWith(
    primary: Cores.verde,
    onPrimary: Colors.white,
    primaryContainer: Cores.painel,
    onPrimaryContainer: Cores.floresta,
    secondary: Cores.oliva,
    onSecondary: Colors.white,
    secondaryContainer: Cores.limaoSuave,
    onSecondaryContainer: Cores.oliva,
    tertiary: Cores.limao,
    surface: Cores.fundo,
    onSurface: Cores.texto,
    onSurfaceVariant: Cores.textoSec,
    outline: Cores.borda,
    outlineVariant: Cores.borda,
    error: Cores.erro,
  );

  final base = ThemeData.light().textTheme.apply(
        bodyColor: Cores.texto,
        displayColor: Cores.floresta,
      );

  final texto = base.copyWith(
    headlineMedium: base.headlineMedium?.copyWith(fontWeight: FontWeight.w700, color: Cores.floresta),
    headlineSmall: base.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: Cores.floresta),
    titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: Cores.floresta),
    titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: Cores.texto),
    titleSmall: base.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: Cores.texto),
    bodyMedium: base.bodyMedium?.copyWith(color: Cores.texto, height: 1.4),
    bodySmall: base.bodySmall?.copyWith(color: Cores.textoSec),
    labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w600),
  );

  final cantos = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: Cores.fundo,
    textTheme: texto,
    dividerTheme: const DividerThemeData(color: Cores.borda, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Cores.verde,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Cores.claro2,
        minimumSize: const Size(0, 52),
        shape: cantos,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Cores.floresta,
        minimumSize: const Size(0, 52),
        side: const BorderSide(color: Cores.borda, width: 1.5),
        shape: cantos,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Cores.verde,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Cores.verde,
      foregroundColor: Colors.white,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: Cores.painel,
      side: const BorderSide(color: Cores.borda),
      labelStyle: const TextStyle(color: Cores.texto, fontSize: 13),
      secondaryLabelStyle: const TextStyle(color: Cores.floresta, fontSize: 13),
      checkmarkColor: Cores.floresta,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Cores.painel,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? Cores.floresta : Cores.textoSec,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? Cores.floresta : Cores.textoSec,
        ),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Cores.floresta,
      contentTextStyle: TextStyle(color: Colors.white),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Cores.verde,
      linearTrackColor: Cores.painel,
    ),
  );
}
