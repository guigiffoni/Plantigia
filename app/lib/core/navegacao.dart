import 'package:flutter/material.dart';

final navigatorKey = GlobalKey<NavigatorState>();

/// Fecha todas as rotas empilhadas e volta para a raiz (login ou shell).
void voltarParaRaiz() {
  navigatorKey.currentState?.popUntil((rota) => rota.isFirst);
}
