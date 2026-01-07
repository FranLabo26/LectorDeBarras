import 'package:flutter/material.dart';
import '../../database_helper.dart';

class SearchProductPage extends StatefulWidget {
  @override
  _SearchProductPageState createState() => _SearchProductPageState();
}

class _SearchProductPageState extends State<SearchProductPage> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _searchProducts();
  }

  Future<void> _searchProducts() async {
    if (_searchController.text.isEmpty) {
      setState(() {
        _searchResults = [];
      });
      return;
    }

    final results = await DatabaseHelper().searchProductsByName(_searchController.text);
    setState(() {
      _searchResults = results;
    });
  }

@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: Text('Buscar Productos'),
    ),
    body: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: <Widget>[
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Nombre del Producto',
              border: OutlineInputBorder(),
              suffixIcon: Icon(Icons.search),
            ),
          ),
          SizedBox(height: 16.0),
          Expanded(
            child: _searchResults.isEmpty
                ? Center(child: Text('No se encontraron productos.'))
                : ListView.builder(
                    itemCount: _searchResults.length,
                    itemBuilder: (context, index) {
                      final product = _searchResults[index];
                      return ListTile(
                        title: Text(product['name'] ?? 'Sin nombre'),
                        subtitle: Text(
                          'Código: ${product['code']}\nDescripción: ${product['description']}\nProveedor: ${product['supplier_name'] ?? 'Desconocido'}',
                        ),
                        trailing: Text('\$${product['price']}'),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
  );
}
}