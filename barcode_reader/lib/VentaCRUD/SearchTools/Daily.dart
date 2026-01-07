import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../database_helper.dart';
import '../../../printer_helper.dart'; // <- ajustá la ruta si es necesario
import 'package:esc_pos_utils/esc_pos_utils.dart';

class DailyPage extends StatefulWidget {
  @override
  _DailyPageState createState() => _DailyPageState();
}

class _DailyPageState extends State<DailyPage> {
  DateTime _today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  double _totalSales = 0.0;
  double _totalCash = 0.0;
  double _totalDigital = 0.0;
  double _totalReparto = 0.0;
  double _totalCheque = 0.0;
  double _totalUnknown = 0.0;

  List<Map<String, dynamic>> _salesForToday = [];

  final NumberFormat currencyFormat = NumberFormat.currency(
    locale: 'es_AR',
    symbol: '\$',
    decimalDigits: 2,
  );

  final String printerName = "POS58 Printer(2)"; // ⚡ Ajustá si tu impresora aparece con otro nombre exacto

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchSalesForToday();
    });
  }

  Future<void> _fetchSalesForToday() async {
    try {
      DateTime startOfDay = DateTime(_today.year, _today.month, _today.day);
      DateTime startOfTomorrow = startOfDay.add(Duration(days: 1));

      List<Map<String, dynamic>> sales = await DatabaseHelper()
          .getSalesWithProductsByDateRange(startOfDay, startOfTomorrow);

      double totalCash = 0.0;
      double totalDigital = 0.0;
      double totalReparto = 0.0;
      double totalCheque = 0.0;
      double totalUnknown = 0.0;

      for (var sale in sales) {
        final totalCost = (sale['totalCost'] as double);
        final paymentMethod = (sale['paymentMethod'] as String?)?.toLowerCase();

        if (paymentMethod == 'efectivo') {
          totalCash += totalCost;
        } else if (paymentMethod == 'digital') {
          totalDigital += totalCost;
        } else if (paymentMethod == 'reparto') {
          totalReparto += totalCost;
        } else if (paymentMethod == 'cheque') {
          totalCheque += totalCost;
        } else {
          totalUnknown += totalCost;
        }
      }

      setState(() {
        _salesForToday = sales;
        _totalSales = totalCash + totalDigital + totalReparto + totalCheque + totalUnknown;
        _totalCash = totalCash;
        _totalDigital = totalDigital;
        _totalReparto = totalReparto;
        _totalCheque = totalCheque;
        _totalUnknown = totalUnknown;
      });
    } catch (e) {
      print('Error al recuperar ventas de hoy: $e');
    }
  }

  /// Armado e impresión del ticket (texto plano usando PrinterHelper.printText)
  void _printSale(Map<String, dynamic> sale) async {
  final products = sale['products'] as List<dynamic>;
  final totalCost = sale['totalCost'] as double;

  final profile = await CapabilityProfile.load();
  final generator = Generator(PaperSize.mm58, profile);

  List<int> bytes = [];

  // Encabezado
  bytes += generator.text('Lavomil',
      styles: PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ));
  bytes += generator.text('Ticket de Venta',
      styles: PosStyles(align: PosAlign.center));
  try {
    final fecha = DateTime.parse(sale['date']);
    bytes += generator.text(DateFormat('dd/MM/yyyy HH:mm').format(fecha),
        styles: PosStyles(align: PosAlign.center));
  } catch (_) {
    bytes += generator.text(sale['date'], styles: PosStyles(align: PosAlign.center));
  }
  bytes += generator.hr();

  // Productos
  for (var product in products) {
    final name = product['name'] ?? '';
    final qty = (product['quantity'] as num).toInt();
    final subtotal = (product['subtotal'] as num).toDouble();

    bytes += generator.row([
      PosColumn(text: name, width: 6),
      PosColumn(text: '${qty}x', width: 2),
      PosColumn(text: '\$${subtotal.toStringAsFixed(2)}', width: 4),
    ]);
  }

  bytes += generator.hr();

  // Total
  bytes += generator.text('TOTAL: \$${totalCost.toStringAsFixed(2)}',
      styles: PosStyles(align: PosAlign.right, bold: true));
  bytes += generator.feed(1);

  // Mensaje de cierre
  bytes += generator.text('¡Gracias por su compra!',
      styles: PosStyles(align: PosAlign.center));
  bytes += generator.cut();

  PrinterHelper.printBytes("POS58 Printer(2)", bytes);
}

  void _showSaleDetails(Map<String, dynamic> sale) {
    showDialog(
      context: context,
      builder: (context) {
        final products = sale['products'] as List<dynamic>;
        return AlertDialog(
          title: Text('Detalle Venta ID: ${sale['id']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...products.map((product) => ListTile(
                      title: Text(product['name']),
                      subtitle: Text(
                          'Cantidad: ${product['quantity']} x ${currencyFormat.format(product['price'])}'),
                      trailing: Text(currencyFormat.format(product['subtotal'])),
                    )),
                const Divider(),
                Text(
                  'Total: ${currencyFormat.format(sale['totalCost'])}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Imprimir Ticket'),
              onPressed: () {
                Navigator.of(context).pop();
                _printSale(sale);
              },
            ),
            TextButton(
              child: const Text('Editar Venta'),
              onPressed: () async {
                Navigator.of(context).pop();
                bool updated = await _showEditSaleDialog(sale);
                if (updated) {
                  _fetchSalesForToday();
                }
              },
            ),
            TextButton(
              child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Confirmar eliminación'),
                    content: const Text('¿Estás seguro de eliminar esta venta?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancelar'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  await DatabaseHelper().deleteSale(sale['id']);
                  Navigator.of(context).pop();
                  _fetchSalesForToday();
                }
              },
            ),
            TextButton(
              child: const Text('Cerrar'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  Future<bool> _showEditSaleDialog(Map<String, dynamic> sale) async {
    bool changed = false;
    String paymentMethod = (sale['paymentMethod'] as String?)?.toLowerCase() ?? 'desconocido';

    await showDialog(
      context: context,
      builder: (context) {
        List<dynamic> products = List.from(sale['products']);
        Map<int, TextEditingController> qtyControllers = {
          for (var p in products) p['salesProductId']: TextEditingController(text: p['quantity'].toString())
        };

        final TextEditingController codeController = TextEditingController();

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Editar Venta ID: ${sale['id']}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Dropdown para cambiar método de pago
                    Row(
                      children: [
                        const Text('Método de pago: '),
                        const SizedBox(width: 8),
                        DropdownButton<String>(
                          value: paymentMethod,
                          items: ['efectivo', 'digital', 'reparto', 'cheque', 'desconocido']
                              .map((method) => DropdownMenuItem(
                                    value: method,
                                    child: Text(method[0].toUpperCase() + method.substring(1)),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                paymentMethod = value;
                              });
                              changed = true;
                            }
                          },
                        ),
                      ],
                    ),

                    const Divider(),

                    // Lista de productos con cantidades editables
                    ...products.map((product) {
                      final controller = qtyControllers[product['salesProductId']]!;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Row(
                          children: [
                            Expanded(flex: 2, child: Text(product['name'])),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: controller,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Cantidad',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(currencyFormat.format(product['subtotal'])),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () async {
                                await DatabaseHelper().removeOneProductFromSaleById(product['salesProductId']);
                                await DatabaseHelper().recalculateSaleTotal(sale['id']);
                                final updatedSales = await DatabaseHelper().getSalesWithProductsByDate(_today);
                                final updatedSale = updatedSales.firstWhere((s) => s['id'] == sale['id']);

                                setState(() {
                                  _salesForToday = updatedSales;
                                  sale['products'] = updatedSale['products'];
                                  products = List.from(updatedSale['products']);
                                  qtyControllers.clear();
                                  for (var p in products) {
                                    qtyControllers[p['salesProductId']] = TextEditingController(text: p['quantity'].toString());
                                  }
                                  changed = true;
                                });

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Producto eliminado de la venta')),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    }),

                    const Divider(),

                    // Campo para agregar productos por código
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: codeController,
                            decoration: const InputDecoration(
                              labelText: 'Código de producto',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add, color: Colors.blue),
                          onPressed: () async {
                            final String code = codeController.text.trim();
                            if (code.isEmpty) return;

                            final product = await DatabaseHelper().getProductByCode(code);
                            if (product == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Producto no encontrado')),
                              );
                              return;
                            }

                            await DatabaseHelper().addProductToSale(
                              saleId: sale['id'],
                              productId: product['id'],
                            );

                            await DatabaseHelper().recalculateSaleTotal(sale['id']);
                            final updatedSales = await DatabaseHelper().getSalesWithProductsByDate(_today);
                            final updatedSale = updatedSales.firstWhere((s) => s['id'] == sale['id']);

                            setState(() {
                              _salesForToday = updatedSales;
                              sale['products'] = updatedSale['products'];
                              products = List.from(updatedSale['products']);
                              qtyControllers.clear();
                              for (var p in products) {
                                qtyControllers[p['salesProductId']] = TextEditingController(text: p['quantity'].toString());
                              }
                              changed = true;
                            });

                            codeController.clear();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Producto "${product['name']}" agregado')),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    // Guardar cantidades
                    for (var product in products) {
                      final controller = qtyControllers[product['salesProductId']]!;
                      final newQty = int.tryParse(controller.text);
                      if (newQty != null && newQty > 0 && newQty != product['quantity']) {
                        await DatabaseHelper().updateSaleProductQuantityById(
                          salesProductId: product['salesProductId'],
                          newQuantity: newQty,
                        );
                        changed = true;
                      }
                    }

                    // Guardar método de pago
                    if (changed) {
                      await DatabaseHelper().updateSalePaymentMethod(
                        saleId: sale['id'],
                        paymentMethod: paymentMethod,
                      );
                    }

                    if (changed) {
                      await DatabaseHelper().recalculateSaleTotal(sale['id']);
                      final updatedSales = await DatabaseHelper().getSalesWithProductsByDate(_today);
                      final updatedSale = updatedSales.firstWhere((s) => s['id'] == sale['id']);

                      setState(() {
                        _salesForToday = updatedSales;
                        sale['products'] = updatedSale['products'];
                        _totalSales = updatedSales.fold(0.0, (sum, s) => sum + (s['totalCost'] as double));
                      });
                    }

                    Navigator.of(context).pop();
                  },
                  child: const Text('Listo'),
                ),
              ],
            );
          },
        );
      },
    );
    return changed;
  }
// Nuevo campo para guardar el turno seleccionado
String _selectedShift = 'Todo el día';

// Método para filtrar las ventas según el turno
List<Map<String, dynamic>> _filterSalesByShift() {
  if (_selectedShift == 'Todo el día') return _salesForToday;

  final isMorning = _selectedShift == 'Mañana';
  return _salesForToday.where((sale) {
    final date = DateTime.parse(sale['date']);
    final hour = date.hour;
    if (isMorning) {
      return hour < 14; // Antes de las 14:00 = turno mañana
    } else {
      return hour >= 14; // Desde las 14:00 = turno tarde
    }
  }).toList();
}

@override
Widget build(BuildContext context) {
  final filteredSales = _filterSalesByShift();

  return Scaffold(
    appBar: AppBar(
      title: const Text('Recuento Diario'),
    ),
    body: Column(
      children: [
        // Selector de turno
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Turno: ', style: TextStyle(fontSize: 16)),
              DropdownButton<String>(
                value: _selectedShift,
                items: const [
                  DropdownMenuItem(value: 'Todo el día', child: Text('Todo el día')),
                  DropdownMenuItem(value: 'Mañana', child: Text('Mañana')),
                  DropdownMenuItem(value: 'Tarde', child: Text('Tarde')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedShift = value;
                    });
                    _recalculateTotalsForShift();
                  }
                },
              ),
            ],
          ),
        ),

        // Totales generales (sin tocar tu estructura)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Text(
            'Total Recaudado Hoy: ${currencyFormat.format(_totalSales)}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Text('Efectivo: ${currencyFormat.format(_totalCash)}',
                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
              Text('Digital: ${currencyFormat.format(_totalDigital)}',
                  style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
              Text('Reparto: ${currencyFormat.format(_totalReparto)}',
                  style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
              Text('Cheque: ${currencyFormat.format(_totalCheque)}',
                  style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.bold)),
              Text('Desconocido: ${currencyFormat.format(_totalUnknown)}',
                  style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const Divider(),

        // Lista de ventas filtradas por turno
        Expanded(
          child: ListView.builder(
            itemCount: filteredSales.length,
            itemBuilder: (context, index) {
              final sale = filteredSales[index];
              final paymentMethod = (sale['paymentMethod'] as String?) ?? 'Desconocido';
              final titleText = paymentMethod.toLowerCase() == 'reparto'
                  ? 'Reparto ID: ${sale['id']}'
                  : 'Venta ID: ${sale['id']}';

              return ListTile(
                title: Text(titleText),
                subtitle: Text(
                  'Total: ${currencyFormat.format(sale['totalCost'])}\nMétodo de pago: $paymentMethod',
                ),
                trailing: Text(DateFormat('kk:mm').format(DateTime.parse(sale['date']))),
                onTap: () => _showSaleDetails(sale),
              );
            },
          ),
        ),
      ],
    ),
  );
}

void _recalculateTotalsForShift() {
  final filteredSales = _filterSalesByShift();

  double totalCash = 0.0;
  double totalDigital = 0.0;
  double totalReparto = 0.0;
  double totalCheque = 0.0;
  double totalUnknown = 0.0;

  for (var sale in filteredSales) {
    final totalCost = (sale['totalCost'] as double);
    final paymentMethod = (sale['paymentMethod'] as String?)?.toLowerCase();

    if (paymentMethod == 'efectivo') {
      totalCash += totalCost;
    } else if (paymentMethod == 'digital') {
      totalDigital += totalCost;
    } else if (paymentMethod == 'reparto') {
      totalReparto += totalCost;
    } else if (paymentMethod == 'cheque') {
      totalCheque += totalCost;
    } else {
      totalUnknown += totalCost;
    }
  }

  setState(() {
    _totalSales = totalCash + totalDigital + totalReparto + totalCheque + totalUnknown;
    _totalCash = totalCash;
    _totalDigital = totalDigital;
    _totalReparto = totalReparto;
    _totalCheque = totalCheque;
    _totalUnknown = totalUnknown;
  });
}


}
