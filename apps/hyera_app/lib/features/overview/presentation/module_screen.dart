import 'package:flutter/material.dart';

import '../../../core/widgets/aurora_shell.dart';

enum AppModule { finance, knowledge, goals, history }

class ModuleScreen extends StatelessWidget {
  const ModuleScreen(this.module, {super.key});

  final AppModule module;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(leading: const DetailBackButton()),
  );
}
