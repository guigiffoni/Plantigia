import 'package:flutter/foundation.dart';

/// Avisa telas abertas que a lista de plantas do usuário ou os sensores mudaram.
class Eventos extends ChangeNotifier {
  int revisao = 0;

  void minhasPlantasMudaram() {
    revisao++;
    notifyListeners();
  }
}
