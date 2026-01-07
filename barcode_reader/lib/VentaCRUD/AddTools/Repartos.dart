import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../database_helper.dart';

class RepartosPage extends StatefulWidget {
  @override
  _RepartosPageState createState() => _RepartosPageState();
}

class _RepartosPageState extends State<RepartosPage> {
  List<Map<String, dynamic>> _productsInSale = [];
  List<TextEditingController> _quantityControllers = [];
  double _totalCost = 0.0;
  final TextEditingController _codeController = TextEditingController();
  final FocusNode _codeFocusNode = FocusNode();

  final NumberFormat currencyFormat = NumberFormat.currency(
    locale: 'es_AR',
    symbol: '\$',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    _codeFocusNode.requestFocus();
  }

  void _addProductToSale(String code) async {
    final product = await DatabaseHelper().getProductByCode(code);
    if (product != null) {
      setState(() {
        _productsInSale.add({
          'product': product,
          'quantity': 1.0,
        });
        _quantityControllers.add(TextEditingController(text: '1.0'));
        _updateTotalCost();
      });
    } else {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Producto no encontrado'),
          content: Text('El código "$code" no existe en la base de datos.'),
          actions: [
            TextButton(
              child: const Text('Ok'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
    }
    _codeFocusNode.requestFocus();
  }

  void _updateTotalCost() {
    _totalCost = _productsInSale.fold(
      0.0,
      (sum, item) => sum + item['product']['price'] * item['quantity'],
    );
  }

  void _changeProductQuantity(int index, double newQuantity) {
    setState(() {
      _productsInSale[index]['quantity'] = newQuantity;
      _updateTotalCost();
    });
  }

  void _removeProductFromSale(int index) {
    setState(() {
      _productsInSale.removeAt(index);
      _quantityControllers[index].dispose();
      _quantityControllers.removeAt(index);
      _updateTotalCost();
    });
  }

  Future<void> _finalizeSale() async {
    if (_productsInSale.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay productos en la venta')),
      );
      return;
    }

    // Guardamos con método "Reparto" para diferenciar
    await DatabaseHelper().createSale(
      _productsInSale,
      _totalCost,
      paymentMethod: "Reparto",
    );

    setState(() {
      _productsInSale.clear();
      _quantityControllers.forEach((controller) => controller.dispose());
      _quantityControllers.clear();
      _totalCost = 0.0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reparto registrado con éxito')),
    );

    _codeFocusNode.requestFocus();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _quantityControllers.forEach((controller) => controller.dispose());
    _codeFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Venta por Reparto'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _codeController,
              focusNode: _codeFocusNode,
              decoration: const InputDecoration(
                labelText: 'Escanear Código de Barras',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (code) {
                _addProductToSale(code);
                _codeController.clear();
              },
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _productsInSale.length,
              itemBuilder: (context, index) {
                final product = _productsInSale[index]['product'];
                final quantity = _productsInSale[index]['quantity'];

                return ListTile(
                  title: Text(product['name']),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Precio: ${currencyFormat.format(product['price'])}'),
                      Row(
                        children: [
                          const Text('Cantidad: '),
                          SizedBox(
                            width: 100,
                            child: TextField(
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 8.0),
                              ),
                              controller: _quantityControllers[index],
                              onChanged: (value) {
                                if (value.isNotEmpty) {
                                  double newQuantity = double.tryParse(value) ?? 1.0;
                                  _changeProductQuantity(index, newQuantity);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () {
                      _removeProductFromSale(index);
                    },
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Costo Total: ${currencyFormat.format(_totalCost)}',
              style: const TextStyle(fontSize: 20.0, fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            onPressed: _finalizeSale,
            child: const Text('Finalizar Reparto'),
          ),
        ],
      ),
    );
  }
}
