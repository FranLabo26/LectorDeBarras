import 'package:flutter/material.dart';
import '../../../database_helper.dart';

class ViewProductsBySupplierPage extends StatefulWidget {
  const ViewProductsBySupplierPage({super.key});

  @override
  State<ViewProductsBySupplierPage> createState() => _ViewProductsBySupplierPageState();
}

class _ViewProductsBySupplierPageState extends State<ViewProductsBySupplierPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  int? _keepSupplierId;
  int? _removeSupplierId;

  Future<List<Map<String, dynamic>>> _getSuppliers() async {
    return await _dbHelper.getAllSuppliers();
  }

  Future<List<Map<String, dynamic>>> _getProductsBySupplier(int supplierId) async {
    return await _dbHelper.getProductsBySupplier(supplierId);
  }

  Future<void> _mergeSuppliers() async {
  if (_keepSupplierId == null || _removeSupplierId == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Seleccioná ambos proveedores')),
    );
    return;
  }

  if (_keepSupplierId == _removeSupplierId) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No podés fusionar el mismo proveedor')),
    );
    return;
  }

  try {
    await _dbHelper.mergeSuppliers(_keepSupplierId!, _removeSupplierId!);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Proveedores fusionados correctamente')),
    );

    setState(() {
      // Resetea los dropdowns y recarga la lista
      _keepSupplierId = null;
      _removeSupplierId = null;
    });
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error al fusionar: $e')),
    );
  }
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos por Proveedor'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _getSuppliers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error al cargar proveedores: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No hay proveedores cargados.'));
          }

          final suppliers = snapshot.data!;

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: suppliers.length,
                  itemBuilder: (context, index) {
                    final supplier = suppliers[index];
                    final supplierId = supplier['id'] as int;

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: ExpansionTile(
                        title: Text(
                          'ID: $supplierId - ${supplier['name']}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (supplier['email'] != null && supplier['email'].isNotEmpty)
                              Text('📧 ${supplier['email']}'),
                            if (supplier['phone'] != null && supplier['phone'].isNotEmpty)
                              Text('📞 ${supplier['phone']}'),
                          ],
                        ),
                        children: [
                          FutureBuilder<List<Map<String, dynamic>>>(
                            future: _getProductsBySupplier(supplierId),
                            builder: (context, productSnapshot) {
                              if (productSnapshot.connectionState == ConnectionState.waiting) {
                                return const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: CircularProgressIndicator(),
                                );
                              } else if (productSnapshot.hasError) {
                                return Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Text('Error al cargar productos: ${productSnapshot.error}'),
                                );
                              } else if (!productSnapshot.hasData || productSnapshot.data!.isEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: Text('No hay productos para este proveedor.'),
                                );
                              }

                              final products = productSnapshot.data!;
                              return Column(
                                children: products.map((product) {
                                  return ListTile(
                                    title: Text(product['name']),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // 🔽 Sección de fusión de proveedores
              const Divider(thickness: 2),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    const Text(
                      'Fusionar Proveedores Duplicados',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            decoration: const InputDecoration(labelText: 'Conservar proveedor (keep)'),
                            value: _keepSupplierId,
                            items: suppliers.map((s) {
                              return DropdownMenuItem<int>(
                                value: s['id'],
                                child: Text('ID: ${s['id']} - ${s['name']}'),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _keepSupplierId = value;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            decoration: const InputDecoration(labelText: 'Eliminar proveedor (remove)'),
                            value: _removeSupplierId,
                            items: suppliers.map((s) {
                              return DropdownMenuItem<int>(
                                value: s['id'],
                                child: Text('ID: ${s['id']} - ${s['name']}'),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _removeSupplierId = value;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.merge_type),
                      label: const Text('Fusionar'),
                      onPressed: _mergeSuppliers,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
