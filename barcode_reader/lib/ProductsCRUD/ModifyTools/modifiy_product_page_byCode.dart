import 'package:flutter/material.dart';
import '../../database_helper.dart'; // Asegúrate de tener esta importación para acceder a la base de datos
import 'edit_product_page.dart'; // Asegúrate de tener la pantalla de modificación reutilizable

class ModifyProductPageByCode extends StatefulWidget {
  @override
  _ModifyProductPageByCodeState createState() => _ModifyProductPageByCodeState();
}

class _ModifyProductPageByCodeState extends State<ModifyProductPageByCode> {
  final _formKey = GlobalKey<FormState>();
  String? _code;

  Future<void> _searchProductByCode(BuildContext context) async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final db = DatabaseHelper();
      final product = await db.getProductByCode(_code!); // Método para obtener producto por código

      if (product != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EditProductPage(product: product),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se encontró ningún producto con ese código.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Modificar Producto por Código'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextFormField(
                decoration: InputDecoration(
                  labelText: 'Código del Producto',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                onSaved: (value) => _code = value,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'El código es obligatorio';
                  }
                  return null;
                },
                onFieldSubmitted: (value) {
                  _code = value;
                  _searchProductByCode(context);
                },
              ),
              SizedBox(height: 16.0),
              ElevatedButton(
                onPressed: () => _searchProductByCode(context),
                child: Text('Buscar Producto'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
