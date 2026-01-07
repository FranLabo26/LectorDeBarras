import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../../database_helper.dart';

class SalesHistoryCalendar extends StatefulWidget {
  @override
  _SalesHistoryCalendarState createState() => _SalesHistoryCalendarState();
}

class _SalesHistoryCalendarState extends State<SalesHistoryCalendar> {
  DateTime _selectedDate = DateTime.now();
  DateTime _focusedDay = DateTime.now();

  // Totales diarios
  double _totalSales = 0.0;
  double _totalCash = 0.0;
  double _totalDigital = 0.0;
  double _totalReparto = 0.0;
  double _totalCheque = 0.0;
  double _totalUnknown = 0.0;

  // Totales mensuales
  double _monthlyTotal = 0.0;
  double _monthlyCash = 0.0;
  double _monthlyDigital = 0.0;
  double _monthlyReparto = 0.0;
  double _monthlyCheque = 0.0;
  double _monthlyUnknown = 0.0;

  List<Map<String, dynamic>> _salesForSelectedDate = [];

  final NumberFormat currencyFormat = NumberFormat.currency(
    locale: 'es_AR',
    symbol: '\$',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchSalesForDate(_selectedDate);
    });
  }

  Future<void> _fetchMonthlyTotal(DateTime date) async {
    try {
      final db = await DatabaseHelper().database;
      final startMonth = DateTime(date.year, date.month, 1);
      final startNextMonth = (date.month < 12)
          ? DateTime(date.year, date.month + 1, 1)
          : DateTime(date.year + 1, 1, 1);

      String startStr = DateFormat('yyyy-MM-ddTHH:mm:ss').format(startMonth);
      String endStr = DateFormat('yyyy-MM-ddTHH:mm:ss').format(startNextMonth);

      final result = await db.rawQuery('''
        SELECT totalCost, paymentMethod 
        FROM sales 
        WHERE date >= ? AND date < ?
      ''', ['$startStr.000Z', '$endStr.000Z']);

      double total = 0.0;
      double cash = 0.0, digital = 0.0, reparto = 0.0, cheque = 0.0, unknown = 0.0;

      for (var sale in result) {
        final totalCost = (sale['totalCost'] as num).toDouble();
        final paymentMethod = (sale['paymentMethod'] as String?)?.toLowerCase();

        total += totalCost;

        if (paymentMethod == 'efectivo') {
          cash += totalCost;
        } else if (paymentMethod == 'digital') {
          digital += totalCost;
        } else if (paymentMethod == 'reparto') {
          reparto += totalCost;
        } else if (paymentMethod == 'cheque') {
          cheque += totalCost;
        } else {
          unknown += totalCost;
        }
      }

      setState(() {
        _monthlyTotal = total;
        _monthlyCash = cash;
        _monthlyDigital = digital;
        _monthlyReparto = reparto;
        _monthlyCheque = cheque;
        _monthlyUnknown = unknown;
      });
    } catch (e) {
      print('Error al obtener total mensual: $e');
    }
  }

  Future<void> _fetchSalesForDate(DateTime date) async {
    try {
      List<Map<String, dynamic>> sales =
          await DatabaseHelper().getSalesWithProductsByDate(date);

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
        _salesForSelectedDate = sales;
        _totalSales = totalCash + totalDigital + totalReparto + totalCheque + totalUnknown;
        _totalCash = totalCash;
        _totalDigital = totalDigital;
        _totalReparto = totalReparto;
        _totalCheque = totalCheque;
        _totalUnknown = totalUnknown;
      });

      await _fetchMonthlyTotal(date);
    } catch (e) {
      print('Error al recuperar ventas: $e');
    }
  }

  void _onDateSelected(DateTime selectedDay, DateTime focusedDay) {
    setState(() {
      _selectedDate = selectedDay;
      _focusedDay = focusedDay;
    });
    _fetchSalesForDate(selectedDay);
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
              child: const Text('Editar Venta'),
              onPressed: () async {
                Navigator.of(context).pop();
                bool updated = await _showEditSaleDialog(sale);
                if (updated) _fetchSalesForDate(_selectedDate);
              },
            ),
            TextButton(
              child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Confirmar eliminación'),
                    content: const Text('¿Estás seguro de que querés eliminar esta venta?'),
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
                  _fetchSalesForDate(_selectedDate);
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
    await showDialog(
      context: context,
      builder: (context) {
        List<dynamic> products = List.from(sale['products']);
        Map<int, TextEditingController> qtyControllers = {
          for (var p in products)
            p['salesProductId']: TextEditingController(text: p['quantity'].toString())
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
                                await DatabaseHelper()
                                    .removeOneProductFromSaleById(product['salesProductId']);
                                await DatabaseHelper().recalculateSaleTotal(sale['id']);
                                final updatedSales = await DatabaseHelper()
                                    .getSalesWithProductsByDate(_selectedDate);
                                final updatedSale =
                                    updatedSales.firstWhere((s) => s['id'] == sale['id']);

                                setState(() {
                                  _salesForSelectedDate = updatedSales;
                                  sale['products'] = updatedSale['products'];
                                  products = List.from(updatedSale['products']);
                                  _totalSales = updatedSales
                                      .fold(0.0, (sum, s) => sum + (s['totalCost'] as double));
                                  qtyControllers.clear();
                                  for (var p in products) {
                                    qtyControllers[p['salesProductId']] =
                                        TextEditingController(text: p['quantity'].toString());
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
                            final updatedSales = await DatabaseHelper()
                                .getSalesWithProductsByDate(_selectedDate);
                            final updatedSale =
                                updatedSales.firstWhere((s) => s['id'] == sale['id']);

                            setState(() {
                              _salesForSelectedDate = updatedSales;
                              sale['products'] = updatedSale['products'];
                              products = List.from(updatedSale['products']);
                              qtyControllers.clear();
                              for (var p in products) {
                                qtyControllers[p['salesProductId']] =
                                    TextEditingController(text: p['quantity'].toString());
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

                    if (changed) {
                      await DatabaseHelper().recalculateSaleTotal(sale['id']);
                      final updatedSales =
                          await DatabaseHelper().getSalesWithProductsByDate(_selectedDate);
                      final updatedSale =
                          updatedSales.firstWhere((s) => s['id'] == sale['id']);

                      setState(() {
                        _salesForSelectedDate = updatedSales;
                        sale['products'] = updatedSale['products'];
                        _totalSales = updatedSales
                            .fold(0.0, (sum, s) => sum + (s['totalCost'] as double));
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ventas Históricas'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Column(
              children: [
                Text(
                  'Total mensual recaudado: ${currencyFormat.format(_monthlyTotal)}',
                  style: const TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Text('Efectivo: ${currencyFormat.format(_monthlyCash)}',
                        style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    Text('Digital: ${currencyFormat.format(_monthlyDigital)}',
                        style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                    Text('Reparto: ${currencyFormat.format(_monthlyReparto)}',
                        style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                    Text('Cheque: ${currencyFormat.format(_monthlyCheque)}',
                        style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.bold)),
                    Text('Desconocido: ${currencyFormat.format(_monthlyUnknown)}',
                        style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),

          TableCalendar(
            focusedDay: _focusedDay,
            firstDay: DateTime(2020, 1, 1),
            lastDay: DateTime.now(),
            calendarFormat: CalendarFormat.month,
            selectedDayPredicate: (day) => isSameDay(day, _selectedDate),
            onDaySelected: _onDateSelected,
            onFormatChanged: (_) {},
            onPageChanged: (focusedDay) {
              setState(() {
                _focusedDay = focusedDay;
              });
              _fetchMonthlyTotal(focusedDay);
            },
          ),

          const SizedBox(height: 16.0),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Column(
              children: [
                Text(
                  'Total Diario Recaudado: ${currencyFormat.format(_totalSales)}',
                  style: const TextStyle(fontSize: 20.0, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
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
              ],
            ),
          ),

          const Divider(),

          Expanded(
            child: ListView.builder(
              itemCount: _salesForSelectedDate.length,
              itemBuilder: (context, index) {
                final sale = _salesForSelectedDate[index];
                String paymentMethod = (sale['paymentMethod'] as String?) ?? 'Desconocido';
                paymentMethod = paymentMethod[0].toUpperCase() + paymentMethod.substring(1);

                String titleText = paymentMethod.toLowerCase() == 'reparto'
                    ? 'Reparto ID: ${sale['id']}'
                    : 'Venta ID: ${sale['id']}';

                return ListTile(
                  title: Text(titleText),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total: ${currencyFormat.format(sale['totalCost'])}'),
                      Text('Método de pago: $paymentMethod',
                          style: TextStyle(
                            fontStyle: FontStyle.italic,
                            color: paymentMethod == 'Efectivo'
                                ? Colors.green
                                : paymentMethod == 'Digital'
                                    ? Colors.blue
                                    : paymentMethod == 'Reparto'
                                        ? Colors.orange
                                        : paymentMethod == 'Cheque'
                                            ? Colors.purple
                                            : Colors.grey,
                          )),
                    ],
                  ),
                  trailing:
                      Text(DateFormat('yyyy-MM-dd – kk:mm').format(DateTime.parse(sale['date']))),
                  onTap: () => _showSaleDetails(sale),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
