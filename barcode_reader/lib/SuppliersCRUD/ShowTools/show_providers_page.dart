import 'package:flutter/material.dart';
import '../../database_helper.dart'; // Asegúrate de tener esta importación

class ShowProvidersPage extends StatefulWidget {
  @override
  _ShowProvidersPageState createState() => _ShowProvidersPageState();
}

class _ShowProvidersPageState extends State<ShowProvidersPage> {
  late Future<List<Map<String, dynamic>>> _providers;

  @override
  void initState() {
    super.initState();
    _providers = _fetchProviders();
  }

  Future<List<Map<String, dynamic>>> _fetchProviders() async {
    final db = DatabaseHelper();
    return await db.getAllSuppliers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mostrar Proveedores'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _providers,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('No hay proveedores disponibles'));
          } else {
            final providers = snapshot.data!;
            return ListView.builder(
              itemCount: providers.length,
              itemBuilder: (context, index) {
                final provider = providers[index];
                return ListTile(
                  title: Text(provider['name']),
                  subtitle: Text('${provider['email']} - ${provider['phone']}'),
                );
              },
            );
          }
        },
      ),
    );
  }
}
