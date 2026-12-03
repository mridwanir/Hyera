import 'package:flutter/material.dart';

void main() {
  runApp(const HyeraApp());
}

/// Root widget HYERA App (app-v0.1.0: kerangka awal).
class HyeraApp extends StatelessWidget {
  const HyeraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HYERA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const Scaffold(body: Center(child: Text('HYERA'))),
    );
  }
}
