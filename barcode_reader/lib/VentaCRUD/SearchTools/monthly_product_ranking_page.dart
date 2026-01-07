import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../database_helper.dart';

class MonthlyProductRankingPage extends StatefulWidget {
  @override
  _MonthlyProductRankingPageState createState() =>
      _MonthlyProductRankingPageState();
}

class _MonthlyProductRankingPageState extends State<MonthlyProductRankingPage> {
  List<Map<String, dynamic>> _ranking = [];
  DateTime _selectedDate = DateTime.now();

  final NumberFormat currencyFormat = NumberFormat.currency(
    locale: 'es_AR',
    symbol: '\$',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    _fetchRanking();
  }

  Future<void> _fetchRanking() async {
    try {
      final db = await DatabaseHelper().database;
      final startMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
      final startNextMonth = DateTime(
          _selectedDate.month < 12 ? _selectedDate.year : _selectedDate.year + 1,
          _selectedDate.month < 12 ? _selectedDate.month + 1 : 1,
          1);

      final result = await db.rawQuery('''
        SELECT p.name, 
               SUM(sp.quantity) as total_quantity, 
               SUM(sp.quantity * p.price) as total_sales
        FROM sales_products sp
        JOIN products p ON sp.productId = p.id
        JOIN sales s ON sp.saleId = s.id
        WHERE s.date >= ? AND s.date < ?
        GROUP BY p.id
        ORDER BY total_quantity DESC
      ''', [startMonth.toIso8601String(), startNextMonth.toIso8601String()]);

      setState(() {
        _ranking = result;
      });
    } catch (e) {
      print('Error al obtener el ranking: $e');
    }
  }

  void _previousMonth() {
    setState(() {
      _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
    });
    _fetchRanking();
  }

  void _nextMonth() {
    setState(() {
      _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1, 1);
    });
    _fetchRanking();
  }

  @override
  Widget build(BuildContext context) {
    final String monthYear =
        DateFormat('MMMM yyyy', 'es_AR').format(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ranking Mensual de Productos'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _previousMonth,
                ),
                Text(
                  monthYear[0].toUpperCase() + monthYear.substring(1),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _nextMonth,
                ),
              ],
            ),
          ),
          Expanded(
            child: _ranking.isEmpty
                ? const Center(child: Text('No hay datos para este mes'))
                : ListView.builder(
                    itemCount: _ranking.length,
                    itemBuilder: (context, index) {
                      final item = _ranking[index];
                      return ListTile(
                        leading: Text(
                          '${index + 1}',
                          style: const TextStyle(fontSize: 18),
                        ),
                        title: Text(item['name']),
                        subtitle: Text('Cantidad: ${item['total_quantity']}'),
                        trailing: Text(
                          currencyFormat.format(item['total_sales']),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
