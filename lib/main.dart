import 'package:flutter/material.dart';
import 'package:realidadaumentada_geoloca_app/core/injection.dart';
import 'package:realidadaumentada_geoloca_app/features/danzas/presentation/pages/danza_page.dart';

void main() {
  setupLocator();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: DanzaPage(),
    );
  }
}
