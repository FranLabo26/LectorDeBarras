import 'package:flutter/material.dart';
import '../../database_helper.dart';

class DeleteSupplierPage extends StatefulWidget {
  const DeleteSupplierPage({Key? key}) : super(key: key);

  @override
  _DeleteSupplierPageState createState() => _DeleteSupplierPageState();
}

class _DeleteSupplierPageState extends State<DeleteSupplierPage> {
  List<Map<String, dynamic>> _suppliers = [];

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  Future<void> _loadSuppliers() async {
    final db = DatabaseHelper();
    final suppliers = await db.getSuppliers();
    setState(() {
      _suppliers = suppliers;
    });
  }

  Future<void> _deleteSupplier(int supplierId) async {
    final db = DatabaseHelper();
    await db.deleteSupplier(supplierId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Proveedor eliminado exitosamente.'),
        backgroundColor: Colors.green,
      ),
    );
    _loadSuppliers(); // Recargar la lista después de eliminar
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Eliminar Proveedor'),
      ),
      body: _suppliers.isEmpty
          ? const Center(
              child: Text('No hay proveedores disponibles.'),
            )
          : ListView.builder(
              itemCount: _suppliers.length,
              itemBuilder: (context, index) {
                final supplier = _suppliers[index];
                return ListTile(
                  title: Text(supplier['name']),
                  subtitle: Text(supplier['email'] ?? 'Sin email'),
                  trailing: IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Confirmar Eliminación'),
                          content: Text(
                              '¿Estás seguro de que quieres eliminar al proveedor "${supplier['name']}"?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Cancelar'),
                            ),
                            TextButton(
                              onPressed: () {
                                _deleteSupplier(supplier['id']);
                                Navigator.of(context).pop();
                              },
                              child: const Text('Eliminar'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
