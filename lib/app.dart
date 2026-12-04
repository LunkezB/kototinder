import 'dart:async';

import 'package:flutter/material.dart';

import 'state/app_controller.dart';
import 'ui/home_shell.dart';

/// Корневой виджет приложения.
///
/// Владеет [AppController]: запускает начальную загрузку в [initState] и
/// освобождает контроллер в [dispose].
class KototinderApp extends StatefulWidget {
  const KototinderApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<KototinderApp> createState() => _KototinderAppState();
}

class _KototinderAppState extends State<KototinderApp> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.init());
  }

  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Кототиндер',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
      ),
      home: HomeShell(controller: widget.controller),
    );
  }
}
