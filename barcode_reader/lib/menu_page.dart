import 'package:flutter/material.dart';
import 'ProductsCRUD/AddTools/add_product_page.dart'; 
import 'ProductsCRUD/ModifyTools/modify_product_page.dart'; 
import 'ProductsCRUD/SearchTools/search_product_page.dart'; 
import 'SuppliersCRUD/ShowTools/show_providers_page.dart';
import 'ProductsCRUD/DeleteTools/delete_product_page.dart';
import 'SuppliersCRUD/AddTools/add_supplier_page.dart';
import 'SuppliersCRUD/DeleteTools/delete_supplier_page.dart';
import 'SuppliersCRUD/ModifyTools/select_suppliers_page.dart';
import 'VentaCRUD/AddTools/sales_page.dart';
import 'VentaCRUD/SearchTools/sales_history_calender.dart';
import 'ProductsCRUD/AddTools/excel_upload_screen.dart';
import 'AumentosCRUD/SearchTools/aumentos_page.dart';
import 'VentaCRUD/SearchTools/monthly_product_ranking_page.dart';
import 'VentaCRUD/AddTools/Repartos.dart';
import 'VentaCRUD/SearchTools/Daily.dart'; 
import 'SuppliersCRUD/ShowTools/view_products_by_supplier_page.dart';


class MenuPage extends StatefulWidget {
  @override
  _MenuPageState createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  bool _isAdmin = false;

  void _showAdminLogin() {
    final TextEditingController userController = TextEditingController();
    final TextEditingController passController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modo Administrador'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: userController,
              decoration: const InputDecoration(labelText: 'Usuario'),
            ),
            TextField(
              controller: passController,
              decoration: const InputDecoration(labelText: 'Contraseña'),
              obscureText: true,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              final user = userController.text.trim();
              final pass = passController.text.trim();
              if (user == 'Lavomil' && pass == '4166') {
                setState(() {
                  _isAdmin = true;
                });
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Modo Administrador activado')),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Usuario o contraseña incorrectos')),
                );
              }
            },
            child: const Text('Entrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menú Principal'),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            const DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.blue,
              ),
              child: Text(
                'Opciones',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                ),
              ),
            ),
            // Modo Administrador
            ListTile(
              title: const Text('Modo Administrador'),
              onTap: _showAdminLogin,
            ),
            ExpansionTile(
              title: const Text('Productos'),
              children: <Widget>[
                ListTile(
                  title: const Text('Agregar Producto'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => AddProductPage()),
                    );
                  },
                ),
                ListTile(
                  title: const Text('Eliminar Producto'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => DeleteProductPage()),
                    );
                  },
                ),
                ListTile(
                  title: const Text('Modificar Producto'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => ModifyProductPage()),
                    );
                  },
                ),
                ListTile(
                  title: const Text('Ver Productos'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => SearchProductPage()),
                    );
                  },
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('Proveedores'),
              children: <Widget>[
                ListTile(
                  title: const Text('Crear Proveedor'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => AddSupplierPage()),
                    );
                  },
                ),
                ListTile(
                  title: const Text('Borrar Proveedor'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => DeleteSupplierPage()),
                    );
                  },
                ),
                ListTile(
                  title: const Text('Modificar Proveedor'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => SelectSupplierPage()),
                    );
                  },
                ),
                ListTile(
                  title: const Text('Mostrar Proveedores'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => ShowProvidersPage()),
                    );
                  },
                ),

                // 🔹 Nuevo botón agregado
                //ListTile(
                //  title: const Text('Ver Productos de Proveedores'),
                //  onTap: () {
                //    // Más adelante reemplazamos esto con la página real
                //    Navigator.push(
                //      context,
                //      MaterialPageRoute(builder: (context) => ViewProductsBySupplierPage()),
                //    );
                //  },
                //),
              ],
            ),
            // 🔹 ListTile independiente de Aumentos al mismo nivel
            ListTile(
              title: const Text('Aumentos'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AumentosPage()),
                );
              },
            ),
          ],
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SalesPage()),
                );
              },
              child: const Text('Iniciar Venta'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => RepartosPage()),
                );
              },
              child: const Text('Agregar Venta Correspondiente a Reparto'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => DailyPage()),
                );
              },
              child: const Text('Recuento Diario'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => MonthlyProductRankingPage()),
                );
              },
              child: const Text('Ranking Mensual de Productos'),
            ),
            const SizedBox(height: 16),
            if (_isAdmin)
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => SalesHistoryCalendar()),
                  );
                },
                child: const Text('Ver Ventas Históricas'),
              ),
          ],
        ),
      ),
    );
  }
}
