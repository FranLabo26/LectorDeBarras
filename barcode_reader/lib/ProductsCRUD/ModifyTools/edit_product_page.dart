import 'package:flutter/material.dart';
import '../../database_helper.dart';

class EditProductPage extends StatefulWidget {
  final Map<String, dynamic> product;

  const EditProductPage({super.key, required this.product});

  @override
  _EditProductPageState createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late String _description;
  late double _price;
  int? _selectedSupplierId;

  List<Map<String, dynamic>> _suppliers = [];

  @override
  void initState() {
    super.initState();
    _name = widget.product['name'];
    _description = widget.product['description'];
    _price = widget.product['price'];
    _selectedSupplierId = widget.product['supplier_id'];

    _loadSuppliers();
  }

  Future<void> _loadSuppliers() async {
    final suppliers = await DatabaseHelper().getAllSuppliers();
    setState(() {
      _suppliers = suppliers;
    });
  }

  Future<void> _updateProduct() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    final dbHelper = DatabaseHelper();
    final oldPrice = widget.product['price'] as double;

    final updatedProduct = {
      'id': widget.product['id'],
      'name': _name,
      'description': _description,
      'price': _price,
      'supplier_id': _selectedSupplierId,
      'code': widget.product['code'],
      'stock': widget.product['stock'],
    };

    // Actualizamos el producto
    await dbHelper.updateProduct(updatedProduct);

    // Calcular y registrar aumento solo si cambió el precio
    if (_price != oldPrice) {
      final percentage = ((_price - oldPrice) / oldPrice) * 100;
      await dbHelper.insertAumento(
        productId: widget.product['id'],
        name: _name,
        oldPrice: oldPrice,
        newPrice: _price,
        percentage: percentage,
      );

      // Mensaje de éxito con aumento
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Producto actualizado (${percentage.toStringAsFixed(2)}% de aumento)',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.green[700],
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else {
      // Mensaje si no hubo cambio en el precio
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producto actualizado sin cambios en el precio'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }

    // Devolver el producto actualizado al llamar Navigator
    Navigator.pop(context, updatedProduct);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Modificar Producto')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                initialValue: _name,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  border: OutlineInputBorder(),
                ),
                onSaved: (value) => _name = value!,
                validator: (value) => value == null || value.isEmpty ? 'El nombre es requerido' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _description,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  border: OutlineInputBorder(),
                ),
                onSaved: (value) => _description = value!,
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _price.toString(),
                decoration: const InputDecoration(
                  labelText: 'Precio',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                onSaved: (value) => _price = double.parse(value!),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'El precio es requerido';
                  if (double.tryParse(value) == null) return 'Ingresa un precio válido';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: _selectedSupplierId,
                decoration: const InputDecoration(
                  labelText: 'Proveedor',
                  border: OutlineInputBorder(),
                ),
                items: _suppliers.map((supplier) {
                  return DropdownMenuItem<int>(
                    value: supplier['id'],
                    child: Text(supplier['name']),
                  );
                }).toList(),
                hint: const Text('Selecciona un proveedor'),
                onChanged: (value) => setState(() => _selectedSupplierId = value),
                validator: (value) => value == null ? 'Selecciona un proveedor' : null,
              ),
              const SizedBox(height: 20),
              Center(
                child: ElevatedButton(
                  onPressed: _updateProduct,
                  child: const Text('Guardar Cambios'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
