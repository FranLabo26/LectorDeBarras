import 'package:barcode_reader/ProductsCRUD/ModifyTools/products_by_supplier_page.dart';
import 'package:flutter/material.dart';
import 'modify_product_page_byName.dart'; // Importa la pantalla de búsqueda
import 'modifiy_product_page_byCode.dart';
import 'select_supplier_page.dart'; // Asegúrate de que este archivo esté correctamente importado
import 'modify_code_bySupplier.dart';

class ModifyProductPage extends StatelessWidget {
  const ModifyProductPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modificar Producto'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: () {
                  // Navegar a la pantalla para modificar por nombre
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => SearchProductByNamePage()),
                  );
                },
                child: const Text('Modificar Producto por Nombre'),
              ),
              const SizedBox(height: 16.0),
              ElevatedButton(
                onPressed: () {
                  // Navegar a la pantalla para modificar por código
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => ModifyProductPageByCode()),
                  );
                },
                child: const Text('Modificar Producto por Código'),
              ),
              const SizedBox(height: 16.0),
              ElevatedButton(
                onPressed: () async {
                // Navegar a la pantalla para seleccionar proveedor
                final selectedSupplier = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SelectSupplierPage()),
                );

                if (selectedSupplier != null) {
                  // Asegúrate de que selectedSupplier tenga la clave 'id'
                  Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProductsBySupplierPage(supplierId: selectedSupplier['id']),
                  ),
                  );
                }
              },
            child: const Text('Modificar precios de productos por Proveedor'),
            ),
            const SizedBox(height: 16.0),
            ElevatedButton(
              onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ModifyProductCodeBySupplierPage()),
             );
            },
          child: const Text('Modificar códigos de productos de un proveedor'),
          ),
            ],
          ),
        ),
      ),
    );
  }
}
