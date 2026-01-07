import 'package:flutter/material.dart';
import '../../database_helper.dart';
import 'edit_product_page.dart';

class SearchProductByNamePage extends StatefulWidget {
  const SearchProductByNamePage({super.key});

  @override
  _SearchProductByNamePageState createState() => _SearchProductByNamePageState();
}

class _SearchProductByNamePageState extends State<SearchProductByNamePage> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _searchProducts(""); // carga inicial vacía
  }

  Future<void> _searchProducts(String query) async {
    final dbHelper = DatabaseHelper();
    List<Map<String, dynamic>> results = [];
    if (query.isNotEmpty) {
      results = await dbHelper.searchProductsByName(query);
    }
    setState(() {
      _searchResults = results;
    });
  }

  Future<void> _editProduct(Map<String, dynamic> product) async {
    // Abrimos la página de edición y esperamos el producto actualizado
    final updatedProduct = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditProductPage(product: product),
      ),
    );

    // Si no se devolvió nada, salir
    if (updatedProduct == null) return;

    // Refrescamos la lista con el producto actualizado
    await _searchProducts(_searchController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buscar Producto por Nombre'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Buscar Producto',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => _searchProducts(value),
            ),
            const SizedBox(height: 16.0),
            Expanded(
              child: _searchResults.isEmpty
                  ? const Center(child: Text("No hay resultados"))
                  : ListView.builder(
                      itemCount: _searchResults.length,
                      itemBuilder: (context, index) {
                        final product = _searchResults[index];
                        return ListTile(
                          title: Text(product['name']),
                          subtitle: Text('Precio: \$${product['price']}'),
                          onTap: () => _editProduct(product),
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
