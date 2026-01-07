import 'package:flutter/material.dart';
import '../../database_helper.dart';

class ModifyProductCodePage extends StatefulWidget {
  final int supplierId;

  const ModifyProductCodePage({super.key, required this.supplierId});

  @override
  _ModifyProductCodePageState createState() => _ModifyProductCodePageState();
}

class _ModifyProductCodePageState extends State<ModifyProductCodePage> {
  List<Map<String, dynamic>> _products = [];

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modificar Código de Producto'),
      ),
      body: ListView.builder(
        itemCount: _products.length,
        itemBuilder: (context, index) {
          final product = _products[index];
          return ListTile(
            title: Text(product['name']),
            subtitle: Text('Código actual: ${product['code']}'),
            onTap: () {
              _showCodeEditDialog(product['id'], product['code']);
            },
          );
        },
      ),
    );
  }

  void _showCodeEditDialog(int productId, String currentCode) {
    final TextEditingController _codeController = TextEditingController(text: currentCode);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Modificar Código'),
          content: TextField(
            controller: _codeController,
            decoration: InputDecoration(
              labelText: 'Nuevo Código',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (newCode) {
              _updateProductCode(productId, newCode);
              Navigator.pop(context);  // Cierra el diálogo automáticamente
            },
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancelar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updateProductCode(int productId, String newCode) async {
    if (newCode.isEmpty) return;

    final codeExists = await DatabaseHelper().productCodeExists(newCode);

    if (codeExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('El código ya existe. Por favor, elige otro.')),
      );
    } else {
      await DatabaseHelper().updateProductCode(productId, newCode);
      await _loadProducts();
    }
  }
}
