import 'package:flutter/material.dart';
import '../../database_helper.dart'; // Asegúrate de importar tu helper de base de datos

class ProductsBySupplierPage extends StatefulWidget {
  final int supplierId;

  const ProductsBySupplierPage({super.key, required this.supplierId});

  @override
  _ProductsBySupplierPageState createState() => _ProductsBySupplierPageState();
}

class _ProductsBySupplierPageState extends State<ProductsBySupplierPage> {
  List<Map<String, dynamic>> _products = [];
  final Set<int> _selectedProductIds = {}; // Maneja los productos seleccionados
  double _percentage = 0.0;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final products = await DatabaseHelper().getProductsBySupplier(widget.supplierId);
    setState(() {
      _products = products;
    });
  }

Future<void> _updatePrices() async {
  if (_selectedProductIds.isEmpty) return;

  final dbHelper = DatabaseHelper();

  for (final productId in _selectedProductIds) {
    final product = await dbHelper.getProductById(productId); // ✅ buscamos por ID real
    if (product == null) {
      print('⚠️ Producto con id $productId no encontrado');
      continue;
    }

    final oldPrice = (product['price'] as num).toDouble();
    var newPrice = oldPrice * (1 + _percentage / 100);
    newPrice = (newPrice / 50).ceil() * 50;

    await dbHelper.updateProduct({
      'id': productId,
      'name': product['name'],
      'description': product['description'],
      'price': newPrice,
      'supplier_id': product['supplier_id'],
      'code': product['code'],
      'stock': product['stock'],
    });

    try {
      await dbHelper.insertAumento(
        productId: productId,
        name: product['name'],
        oldPrice: oldPrice,
        newPrice: newPrice,
        percentage: _percentage,
      );
    } catch (e) {
      print('⚠️ Error al registrar aumento: $e');
    }

    print('✅ Producto ${product['name']} actualizado de $oldPrice → $newPrice');
  }

  await _loadProducts();

  if (mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Aumento aplicado y registrado exitosamente'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos por Proveedor'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                labelText: 'Porcentaje de Aumento',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              onChanged: (value) {
                setState(() {
                  _percentage = double.tryParse(value) ?? 0.0;
                });
              },
            ),
          ),
          ElevatedButton(
            onPressed: _updatePrices,
            child: const Text('Aplicar Aumento'),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _products.length,
              itemBuilder: (context, index) {
                final product = _products[index];
                final productId = product['id'];
                final productName = product['name'];
                final productPrice = product['price'];
                final isSelected = _selectedProductIds.contains(productId);

                return ListTile(
                  title: Text(productName ?? 'Sin nombre'),
                  subtitle: Text('Precio: \$${productPrice ?? 0.0}'),
                  trailing: Checkbox(
                    value: isSelected,
                    onChanged: (checked) {
                      setState(() {
                        if (checked == true) {
                          _selectedProductIds.add(productId);
                        } else {
                          _selectedProductIds.remove(productId);
                        }
                      });
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
