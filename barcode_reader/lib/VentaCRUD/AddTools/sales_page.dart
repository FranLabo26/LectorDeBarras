import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:esc_pos_utils/esc_pos_utils.dart';
import '../../../database_helper.dart';
import '../../../printer_helper.dart';

class SalesPage extends StatefulWidget {
  @override
  _SalesPageState createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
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

  Future<String?> _selectPaymentMethod() async {
    return await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seleccionar método de pago'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Efectivo'),
              leading: const Icon(Icons.money),
              onTap: () => Navigator.of(context).pop('Efectivo'),
            ),
            ListTile(
              title: const Text('Digital'),
              leading: const Icon(Icons.credit_card),
              onTap: () => Navigator.of(context).pop('Digital'),
            ),
            ListTile(
              title: const Text('Cheque'),
              leading: const Icon(Icons.description),
              onTap: () => Navigator.of(context).pop('Cheque'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _finalizeSale({bool silent = false}) async {
    if (_productsInSale.isEmpty) {
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No hay productos en la venta')),
        );
      }
      return;
    }

    String? selectedMethod = await _selectPaymentMethod();
    if (selectedMethod == null) return;

    await DatabaseHelper().createSale(
      _productsInSale,
      _totalCost,
      paymentMethod: selectedMethod,
    );

    setState(() {
      _productsInSale.clear();
      _quantityControllers.forEach((controller) => controller.dispose());
      _quantityControllers.clear();
      _totalCost = 0.0;
    });

    if (!silent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Venta finalizada con éxito')),
      );
    }

    _codeFocusNode.requestFocus();
  }

  /// 🔹 Imprimir ticket en la impresora POS58
  Future<void> _printTicket() async {
    if (_productsInSale.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay productos para imprimir')),
      );
      return;
    }

    String? selectedMethod = await _selectPaymentMethod();
    if (selectedMethod == null) return;

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);

    List<int> bytes = [];

    // Encabezado
    bytes += generator.text('Lavomil',
        styles: PosStyles(
            align: PosAlign.center,
            bold: true,
            height: PosTextSize.size2,
            width: PosTextSize.size2));
    bytes += generator.text('Ticket de Venta',
        styles: PosStyles(align: PosAlign.center));
    bytes += generator.text(DateTime.now().toString(),
        styles: PosStyles(align: PosAlign.center));
    bytes += generator.hr();

    // Productos
    for (var item in _productsInSale) {
      final product = item['product'];
      final qty = item['quantity'];
      final price = product['price'];
      final subtotal = qty * price;

      bytes += generator.row([
        PosColumn(text: product['name'], width: 6),
        PosColumn(text: '${qty.toStringAsFixed(0)}x', width: 2),
        PosColumn(text: '\$${subtotal.toStringAsFixed(2)}', width: 4),
      ]);
    }

    bytes += generator.hr();

    // Total
    bytes += generator.text('TOTAL: \$${_totalCost.toStringAsFixed(2)}',
        styles: PosStyles(align: PosAlign.right, bold: true));
    bytes += generator.text('Pago: $selectedMethod',
        styles: PosStyles(align: PosAlign.right));
    bytes += generator.feed(1);

    // Mensaje de cierre
    bytes += generator.text('¡Gracias por su compra!',
        styles: PosStyles(align: PosAlign.center));
    bytes += generator.cut();

    try {
      // ⬇️ Intentar imprimir
      PrinterHelper.printBytes("POS58 Printer(2)", bytes);

      // ✅ Guardar la venta en la BD
      await DatabaseHelper().createSale(
        _productsInSale,
        _totalCost,
        paymentMethod: selectedMethod,
      );

      setState(() {
        _productsInSale.clear();
        _quantityControllers.forEach((controller) => controller.dispose());
        _quantityControllers.clear();
        _totalCost = 0.0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Venta finalizada e impresa con éxito')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '⚠️ No se pudo imprimir el ticket.\nError: $e',
          ),
        ),
      );
    }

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
        title: const Text('Venta en Proceso'),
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
                      Text(
                        'Precio: ${currencyFormat.format(product['price'])}',
                      ),
                      Row(
                        children: [
                          const Text('Cantidad: '),
                          SizedBox(
                            width: 100,
                            child: TextField(
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0),
                              ),
                              controller: _quantityControllers[index],
                              onChanged: (value) {
                                if (value.isNotEmpty) {
                                  double newQuantity =
                                      double.tryParse(value) ?? 1.0;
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
              style: const TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: _finalizeSale,
            child: const Text('Finalizar Venta'),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _printTicket,
            child: const Text('Imprimir Ticket'),
          ),
        ],
      ),
    );
  }
}
