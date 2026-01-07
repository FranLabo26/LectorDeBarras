import 'package:flutter/material.dart';
import '../../database_helper.dart'; // Asegúrate de importar la clase DatabaseHelper

class ModifySupplierPage extends StatefulWidget {
  final Map<String, dynamic> supplier;

  ModifySupplierPage({required this.supplier});

  @override
  _ModifySupplierPageState createState() => _ModifySupplierPageState();
}

class _ModifySupplierPageState extends State<ModifySupplierPage> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late String _email;
  late String _phone;

  @override
  void initState() {
    super.initState();
    _name = widget.supplier['name'];
    _email = widget.supplier['email'] ?? '';
    _phone = widget.supplier['phone'] ?? '';
  }

  Future<void> _updateSupplier() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final updatedSupplier = {
        'id': widget.supplier['id'],
        'name': _name,
        'email': _email,
        'phone': _phone,
      };

      await DatabaseHelper().updateSupplier(updatedSupplier);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Proveedor actualizado exitosamente')),
      );

      Navigator.pop(context); // Regresa a la pantalla anterior
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Modificar Proveedor'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                initialValue: _name,
                decoration: InputDecoration(
                  labelText: 'Nombre',
                  border: OutlineInputBorder(),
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
                initialValue: _email,
                decoration: InputDecoration(
                  labelText: 'Correo Electrónico',
                  border: OutlineInputBorder(),
                ),
                onSaved: (value) => _email = value!,
                validator: (value) {
                  if (value != null && value.isNotEmpty && !RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
                    return 'Ingresa un correo válido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16.0),
              TextFormField(
                initialValue: _phone,
                decoration: InputDecoration(
                  labelText: 'Teléfono',
                  border: OutlineInputBorder(),
                ),
                onSaved: (value) => _phone = value!,
              ),
              const SizedBox(height: 20.0),
              Center(
                child: SizedBox(
                  width: 200,
                  child: ElevatedButton(
                    onPressed: _updateSupplier,
                    child: Text('Actualizar Proveedor'),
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
