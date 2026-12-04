import 'dart:async';

import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import 'cat_card_screen.dart';

/// Каркас приложения: нижняя навигация между экраном кота и каталогом пород.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _onDestinationSelected(int index) {
    setState(() => _index = index);
    if (index == 1) {
      // Ленивая загрузка пород при первом открытии вкладки (идемпотентно).
      unawaited(widget.controller.loadBreeds());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          CatCardScreen(controller: widget.controller),
          const _BreedsPlaceholder(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onDestinationSelected,
        destinations: [
          const NavigationDestination(icon: Icon(Icons.pets), label: 'Кот'),
          NavigationDestination(
            icon: Semantics(
              key: const Key('breeds_tab'),
              identifier: 'breeds_tab',
              child: const Icon(Icons.list_alt),
            ),
            label: 'Породы',
          ),
        ],
      ),
    );
  }
}

/// Временная заглушка каталога пород (реализуется в подэтапе 4.3).
class _BreedsPlaceholder extends StatelessWidget {
  const _BreedsPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text('Каталог пород — заглушка (реализуется в 4.3)'),
    );
  }
}
