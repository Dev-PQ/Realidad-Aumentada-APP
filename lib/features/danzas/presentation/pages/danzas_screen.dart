import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/danza_bloc.dart';
import '../../domain/entities/danza.dart';

class DanzasScreen extends StatefulWidget {
  @override
  _DanzasScreenState createState() => _DanzasScreenState();
}

class _DanzasScreenState extends State<DanzasScreen> {
  @override
  void initState() {
    super.initState();
    context.read<DanzaBloc>().cargarDanzas();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Danzas Folclóricas")),
      body: BlocBuilder<DanzaBloc, List<Danza>>(
        builder: (context, danzas) {
          if (danzas.isEmpty) {
            return Center(child: CircularProgressIndicator());
          }
          return ListView.builder(
            itemCount: danzas.length,
            itemBuilder: (context, index) {
              final danza = danzas[index];
              return ListTile(
                title: Text(danza.nombre),
                subtitle: Text(danza.categoria),
                leading: Image.network(danza.imagenUrl,
                    width: 50, height: 50, fit: BoxFit.cover),
                onTap: () {
                  // Navegar a detalles
                },
              );
            },
          );
        },
      ),
    );
  }
}
