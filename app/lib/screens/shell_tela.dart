import 'package:flutter/material.dart';

import 'catalogo_tela.dart';
import 'identificar_tela.dart';
import 'inicio_tela.dart';
import 'minhas_plantas_tela.dart';
import 'perfil_tela.dart';

/// Navegação principal (barra inferior com 5 abas).
class ShellTela extends StatefulWidget {
  const ShellTela({super.key});

  @override
  State<ShellTela> createState() => _ShellTelaState();
}

class _ShellTelaState extends State<ShellTela> {
  int _indice = 0;

  void _irPara(int i) => setState(() => _indice = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _indice,
        children: [
          InicioTela(onIrPara: _irPara),
          const CatalogoTela(),
          const IdentificarTela(),
          MinhasPlantasTela(onIrPara: _irPara),
          const PerfilTela(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFD5E6D9))),
        ),
        child: NavigationBar(
          selectedIndex: _indice,
          onDestinationSelected: _irPara,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Início',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Catálogo',
            ),
            NavigationDestination(
              icon: Icon(Icons.photo_camera_outlined),
              selectedIcon: Icon(Icons.photo_camera_rounded),
              label: 'Identificar',
            ),
            NavigationDestination(
              icon: Icon(Icons.yard_outlined),
              selectedIcon: Icon(Icons.yard_rounded),
              label: 'Minhas',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
