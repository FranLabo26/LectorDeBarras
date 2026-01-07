import 'package:flutter/material.dart';
import '../../database_helper.dart'; // Asegúrate de importar la clase DatabaseHelper
import 'modify_supplier_page.dart'; // Importa la página de modificación de proveedor

class SelectSupplierPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Seleccionar Proveedor'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: DatabaseHelper().getAllSuppliers(), // Método para obtener todos los proveedores
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error al cargar proveedores'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('No hay proveedores disponibles'));
          } else {
            final suppliers = snapshot.data!;
            return ListView.builder(
              itemCount: suppliers.length,
              itemBuilder: (context, index) {
                final supplier = suppliers[index];
                return ListTile(
                  title: Text(supplier['name']),
                  subtitle: Text(supplier['email'] ?? ''),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ModifySupplierPage(supplier: supplier),
                      ),
                    );
                  },
                );
              },
            );
          }
        },
      ),
    );
  }
}
