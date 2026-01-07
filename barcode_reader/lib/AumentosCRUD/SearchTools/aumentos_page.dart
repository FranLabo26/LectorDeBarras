import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../database_helper.dart'; // Asegúrate de importar tu helper de DB

class AumentosPage extends StatefulWidget {
  const AumentosPage({super.key});

  @override
  State<AumentosPage> createState() => _AumentosPageState();
}

class _AumentosPageState extends State<AumentosPage> {
  final dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> proveedores = [];
  String _searchQuery = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final provs = await dbHelper.getAllSuppliers(); // lista de proveedores
    List<Map<String, dynamic>> proveedoresWithAumentos = [];

    for (var prov in provs) {
      final aumentosOriginal = await dbHelper.getAumentosBySupplier(prov['id']);
      // Crear una lista mutable para poder ordenar
      final aumentos = List<Map<String, dynamic>>.from(aumentosOriginal);

      // Ordenar por fecha descendente
      aumentos.sort((a, b) {
        final dateA = DateTime.tryParse(a['date']) ?? DateTime(1970);
        final dateB = DateTime.tryParse(b['date']) ?? DateTime(1970);
        return dateB.compareTo(dateA);
      });

      proveedoresWithAumentos.add({
        'id': prov['id'],
        'name': prov['name'],
        'aumentos': aumentos,
      });
    }

    setState(() {
      proveedores = proveedoresWithAumentos;
      _loading = false;
    });
  }

  String _formatDate(String rawDate) {
    try {
      final dt = DateTime.parse(rawDate);
      return DateFormat('dd/MM HH:mm').format(dt);
    } catch (e) {
      return rawDate; // Si no puede parsear, retorna la fecha original
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredProveedores = proveedores.where((prov) {
      final name = prov['name']?.toLowerCase() ?? '';
      return name.contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aumentos Históricos'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'Buscar proveedor',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: filteredProveedores.length,
                    itemBuilder: (context, index) {
                      final proveedor = filteredProveedores[index];
                      final aumentos = proveedor['aumentos'] as List<Map<String, dynamic>>;

                      return ExpansionTile(
                        title: Text(proveedor['name']),
                        children: aumentos.map<Widget>((aumento) {
                          return ListTile(
                            title: Text(aumento['name']),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Porcentaje: ${aumento['percentage']}%'),
                                Text('Fecha: ${_formatDate(aumento['date'])}'),
                                Text('Precio anterior: \$${aumento['old_price']}'),
                                Text('Precio nuevo: \$${aumento['new_price']}'),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
