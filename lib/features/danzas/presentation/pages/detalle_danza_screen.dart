import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../domain/entities/danza.dart';
import 'package:url_launcher/url_launcher.dart';

class DetalleDanzaScreen extends StatelessWidget {
  final Danza danza;

  DetalleDanzaScreen({required this.danza});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(danza.nombre),
        actions: [
          IconButton(
            icon: Icon(Icons.share),
            onPressed: _compartirDanza,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Image.network(danza.imagenUrl, height: 250, fit: BoxFit.cover),
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(danza.nombre,
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  SizedBox(height: 10),
                  Text("Categoría: ${danza.categoria}",
                      style: TextStyle(fontSize: 18)),
                  SizedBox(height: 10),
                  Text(danza.descripcion, style: TextStyle(fontSize: 16)),
                  if (danza.urlDanza != null && danza.urlDanza!.isNotEmpty)
                    ElevatedButton.icon(
                      icon: Icon(Icons.open_in_browser),
                      label: Text("Ver más"),
                      onPressed: () async {
                        final url = Uri.parse(danza.urlDanza!);
                        if (await canLaunchUrl(url)) {
                          await launchUrl(url);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text("No se pudo abrir el enlace")));
                        }
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _compartirDanza() {
    String mensaje = '''
🎶 Conoce la danza folclórica "${danza.nombre}" 🎭

📍 Categoría: ${danza.categoria}
📜 Descripción: ${danza.descripcion}
''';

    if (danza.urlDanza != null && danza.urlDanza!.isNotEmpty) {
      mensaje += '\n🌍 Más información aquí: ${danza.urlDanza}';
    }

    Share.share(mensaje);
  }
}
