import 'package:flutter/material.dart';
import '../../database_helper.dart'; // Asegúrate de importar la clase DatabaseHelper

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  _AddProductPageState createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late String _description;
  late double _price;
  String? _selectedSupplier;
  late String _code;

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
      if (_suppliers.isNotEmpty) {
        _selectedSupplier = null; // Inicializa como null para que el DropdownButtonFormField aparezca vacío
      }
    });
  }

  // Función para verificar si el código de barras ya existe en la base de datos
  Future<bool> _codeExists(String code) async {
    final db = await DatabaseHelper().database;
    final result = await db.query(
      'products',
      where: 'code = ?',
      whereArgs: [code],
    );
    return result.isNotEmpty;
  }

  Future<void> _addProduct() async {
    // Verificar si el código ya existe
    final exists = await _codeExists(_code);
    if (exists) {
      // Mostrar un mensaje de error si el código ya existe
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('El código de barras ya existe.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Si el código no existe, insertar el producto
    final product = {
      'name': _name,
      'description': _description,
      'price': _price,
      'supplier_id': int.parse(_selectedSupplier!),
      'code': _code,
      'stock': 0,
    };

    await DatabaseHelper().insertProduct(product);

    // Volver a la pantalla anterior
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agregar Nuevo Producto'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                decoration: InputDecoration(
                  labelText: 'Nombre',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                onSaved: (value) => _name = value!,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'El nombre es requerido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16.0),
              TextFormField(
                decoration: InputDecoration(
                  labelText: 'Descripción',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                onSaved: (value) => _description = value!,
              ),
              const SizedBox(height: 16.0),
              TextFormField(
                decoration: InputDecoration(
                  labelText: 'Precio',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                keyboardType: TextInputType.number,
                onSaved: (value) => _price = double.parse(value!),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'El precio es requerido';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Ingresa un precio válido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16.0),
              DropdownButtonFormField<String>(
                value: _selectedSupplier,
                items: _suppliers.map((supplier) {
                  return DropdownMenuItem<String>(
                    value: supplier['id'].toString(),
                    child: Text(supplier['name']),
                  );
                }).toList(),
                decoration: InputDecoration(
                  labelText: 'Proveedor',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                onChanged: (value) => setState(() {
                  _selectedSupplier = value;
                }),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Selecciona un proveedor';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16.0),
              TextFormField(
                decoration: InputDecoration(
                  labelText: 'Código',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                onSaved: (value) => _code = value!,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'El código es requerido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20.0),
              Center(
                child: SizedBox(
                  width: 200, // Ajusta el ancho del botón según tu preferencia
                  child: ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        _formKey.currentState!.save();
                        _addProduct();
                      }
                    },
                    child: const Text('Agregar Producto'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
