import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    // Inicializa sqflite_common_ffi para entornos de escritorio
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    _database = await _initDatabase();

    // 🔥 Guardar la ruta de la base de datos para depuración
    String dbPath = _database!.path;
    final logFile = File('database_path_log.txt');
    await logFile.writeAsString('Database path: $dbPath');

    return _database!;
  }

  Future<String> getDatabasePath() async {
    final directory = await getApplicationDocumentsDirectory();
    return join(directory.path, 'products.db');
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    print('Ruta de la base de datos: $dbPath');

    return await openDatabase(
      join(dbPath, 'products.db'),
      version: 6, // 🔥 Subimos versión a 6
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE suppliers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT,
            phone TEXT
          );
        ''');

        await db.execute('''
          CREATE TABLE products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            description TEXT,
            price REAL,
            supplier_id INTEGER,
            code TEXT UNIQUE NOT NULL,
            stock INTEGER,
            FOREIGN KEY (supplier_id) REFERENCES suppliers(id)
          );
        ''');

        await db.execute('''
          CREATE TABLE sales (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT,
            totalCost REAL,
            paymentMethod TEXT
          );
        ''');

        await db.execute('''
          CREATE TABLE sales_products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            saleId INTEGER,
            productId INTEGER,
            quantity INTEGER,
            FOREIGN KEY (saleId) REFERENCES sales(id),
            FOREIGN KEY (productId) REFERENCES products(id)
          );
        ''');

        // Nueva tabla aumentos con la estructura solicitada
        await db.execute('''
          CREATE TABLE IF NOT EXISTS aumentos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            product_id INTEGER,
            name TEXT,
            old_price REAL,
            new_price REAL,
            percentage REAL,
            date TEXT,
            FOREIGN KEY (product_id) REFERENCES products(id)
          );
        ''');
      },

      // 🔥 Este bloque se ejecuta si ya existe una versión anterior
      onUpgrade: (db, oldVersion, newVersion) async {
        print('Actualizando base de datos de v$oldVersion a v$newVersion...');
        if (oldVersion < 5) {
          await db.execute("ALTER TABLE sales ADD COLUMN paymentMethod TEXT");
        }
        if (oldVersion < 6) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS aumentos (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              product_id INTEGER,
              name TEXT,
              old_price REAL,
              new_price REAL,
              percentage REAL,
              date TEXT,
              FOREIGN KEY (product_id) REFERENCES products(id)
            );
          ''');
          print('✅ Tabla aumentos creada o ya existente');
        }
      },
    );
  }

  Future<void> deleteSupplier(int id) async {
    final db = await database;
    await db.delete('suppliers', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> createSale(
    List<Map<String, dynamic>> productsInSale,
    double totalCost, {
    String? paymentMethod,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final saleId = await txn.insert('sales', {
        'date': DateTime.now().toIso8601String(),
        'totalCost': totalCost,
        'paymentMethod': paymentMethod,
      });

      for (var item in productsInSale) {
        await txn.insert('sales_products', {
          'saleId': saleId,
          'productId': item['product']['id'],
          'quantity': item['quantity'],
        });
      }
    });
  }

  Future<List<Map<String, dynamic>>> getSales() async {
    final db = await database;
    return await db.query('sales');
  }

  Future<List<Map<String, dynamic>>> getSalesByDate(DateTime date) async {
    final db = await database;
    String startDateStr = DateFormat('yyyy-MM-ddTHH:mm:ss').format(date);
    String endDateStr =
        DateFormat('yyyy-MM-ddTHH:mm:ss').format(date.add(Duration(days: 1)));

    final sales = await db.query(
      'sales',
      where: 'date >= ? AND date < ?',
      whereArgs: ['$startDateStr.000Z', '$endDateStr.000Z'],
    );
    print('Ventas recuperadas: $sales');
    return sales;
  }

  Future<List<Map<String, dynamic>>> getSaleProducts(int saleId) async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT sp.productId, p.name, p.price, sp.quantity 
      FROM sales_products sp 
      JOIN products p ON sp.productId = p.id 
      WHERE sp.saleId = ?
    ''', [saleId]);

    return result.map((item) {
      // Normalizar price y quantity (protege contra null y contra tipos inesperados)
      final double price = (item['price'] is num) ? (item['price'] as num).toDouble() : (item['price'] != null ? double.tryParse(item['price'].toString()) ?? 0.0 : 0.0);
      final int quantity = (item['quantity'] is int) ? (item['quantity'] as int) : (item['quantity'] is num ? (item['quantity'] as num).toInt() : (item['quantity'] != null ? int.tryParse(item['quantity'].toString()) ?? 0 : 0));

      final double subtotal = price * quantity;

      return {
        'productId': item['productId'],
        'name': item['name'],
        'price': price,
        'quantity': quantity,
        'subtotal': subtotal,
      };
    }).toList();
  }

  Future<List<Map<String, dynamic>>> getAllSuppliers() async {
    final db = await _initDatabase();
    return await db.query('suppliers');
  }

  Future<void> _deleteDatabase() async {
    final dbPath = await getDatabasesPath();
    await deleteDatabase(join(dbPath, 'products.db'));
  }

  Future<void> insertSupplier(Map<String, dynamic> supplier) async {
    final db = await database;
    await db.insert('suppliers', supplier);
  }

  Future<List<Map<String, dynamic>>> getSuppliers() async {
    final db = await database;
    return await db.query('suppliers');
  }

  Future<Map<String, dynamic>?> getSupplierByName(String name) async {
    final db = await database;
    final result =
        await db.query('suppliers', where: 'name = ?', whereArgs: [name]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<void> insertProduct(Map<String, dynamic> product) async {
    final db = await database;
    await db.insert('products', product);
  }

  Future<List<Map<String, dynamic>>> searchProductsByName(String name) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT p.*, s.name AS supplier_name
      FROM products p
      LEFT JOIN suppliers s ON p.supplier_id = s.id
      WHERE p.name LIKE ?
    ''', ['%$name%']);
  }

  Future<int> updateProductCode(int productId, String newCode) async {
    final db = await database;
    return await db.update(
      'products',
      {'code': newCode},
      where: 'id = ?',
      whereArgs: [productId],
    );
  }

  Future<bool> productCodeExists(String code) async {
    final db = await database;
    var result =
        await db.query('products', where: 'code = ?', whereArgs: [code]);
    return result.isNotEmpty;
  }

  Future<void> updateSupplier(Map<String, dynamic> supplier) async {
    final db = await database;
    await db.update(
      'suppliers',
      supplier,
      where: 'id = ?',
      whereArgs: [supplier['id']],
    );
  }

  Future<void> deleteProduct(int id) async {
    final db = await database;
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updatePricesByProductIds(
      List<int> productIds, double percentage) async {
    final db = await database;
    for (final id in productIds) {
      final product =
          await db.query('products', where: 'id = ?', whereArgs: [id]);
      if (product.isNotEmpty) {
        final oldPrice = product.first['price'] as double;
        var newPrice = oldPrice * (1 + percentage / 100);
        newPrice = (newPrice / 50).ceil() * 50;
        await db.update('products', {'price': newPrice},
            where: 'id = ?', whereArgs: [id]);
      }
    }
  }

  Future<Map<String, dynamic>?> getProductByCode(String code) async {
    final db = await database;
    final result =
        await db.query('products', where: 'code = ?', whereArgs: [code]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<void> updateProduct(Map<String, dynamic> product) async {
    final db = await database;
    await db.update('products', {
      'name': product['name'],
      'description': product['description'],
      'price': product['price'],
      'supplier_id': product['supplier_id'],
      'code': product['code'],
      'stock': product['stock'],
    }, where: 'id = ?', whereArgs: [product['id']]);
  }

  Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await database;
    return await db.query('products');
  }

  Future<List<Map<String, dynamic>>> getProductsBySupplier(
      int supplierId) async {
    final db = await database;
    return await db
        .query('products', where: 'supplier_id = ?', whereArgs: [supplierId]);
  }

  Future<List<Map<String, dynamic>>> getSalesWithProductsByDate(DateTime date) async {
    final db = await database;

    DateTime startOfDay = DateTime(date.year, date.month, date.day);
    DateTime startOfTomorrow = startOfDay.add(Duration(days: 1));

    String startDateStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(startOfDay);
    String endDateStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(startOfTomorrow);

    final rawSales = await db.query(
      'sales',
      where: 'date >= ? AND date < ?',
      whereArgs: [
        startDateStr,
        endDateStr,
      ],
    );

    final List<Map<String, dynamic>> sales = [];

    for (final rawSale in rawSales) {
      final sale = Map<String, dynamic>.from(rawSale);
      final int saleId = sale['id'];

      final List<Map<String, dynamic>> products = await db.rawQuery('''
        SELECT 
          sp.id AS salesProductId,
          sp.productId,
          p.name,
          p.price,
          sp.quantity,
          (p.price * sp.quantity) AS subtotal
        FROM sales_products sp
        JOIN products p ON sp.productId = p.id
        WHERE sp.saleId = ?
      ''', [saleId]);

      sale['products'] = products;
      sales.add(sale);
    }

    return sales;
  }

  Future<List<Map<String, dynamic>>> getSalesWithProductsByDateRange(
      DateTime start, DateTime end) async {
    final db = await database;

    // Formateamos las fechas en el mismo formato que está guardado en la base
    String startStr = DateFormat('yyyy-MM-ddTHH:mm:ss').format(start);
    String endStr = DateFormat('yyyy-MM-ddTHH:mm:ss').format(end);

    // Obtenemos las ventas dentro del rango
    final rawSales = await db.query(
      'sales',
      where: 'date >= ? AND date < ?',
      whereArgs: [startStr, endStr],
    );

    final List<Map<String, dynamic>> sales = [];

    for (final rawSale in rawSales) {
      final sale = Map<String, dynamic>.from(rawSale);
      final int saleId = sale['id'];

      // Obtenemos los productos asociados a cada venta
      final List<Map<String, dynamic>> products = await db.rawQuery('''
        SELECT 
          sp.id AS salesProductId,
          sp.productId,
          p.name,
          p.price,
          sp.quantity,
          (p.price * sp.quantity) AS subtotal
        FROM sales_products sp
        JOIN products p ON sp.productId = p.id
        WHERE sp.saleId = ?
      ''', [saleId]);

      sale['products'] = products;
      sales.add(sale);
    }

    return sales;
  }

  Future<void> updateSalePaymentMethod({required int saleId, required String paymentMethod}) async {
    final db = await database;
    await db.update(
      'sales',
      {'paymentMethod': paymentMethod},
      where: 'id = ?',
      whereArgs: [saleId],
    );
  }

  Future<void> deleteSalesProductById(int id) async {
    final db = await database;
    await db.delete(
      'sales_products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> recalculateSaleTotal(int saleId) async {
    final db = await database;

    // Calcular el nuevo total sumando los subtotales de los productos
    final result = await db.rawQuery('''
      SELECT SUM(p.price * sp.quantity) as total
      FROM sales_products sp
      JOIN products p ON sp.productId = p.id
      WHERE sp.saleId = ?
    ''', [saleId]);

    final total = result.first['total'] ?? 0.0;

    // Actualizar el total en la tabla sales
    await db.update(
      'sales',
      {'totalCost': total},
      where: 'id = ?',
      whereArgs: [saleId],
    );
  }

  Future<void> removeOneProductFromSaleById(int salesProductId) async {
    final db = await database;

    final result = await db.query(
      'sales_products',
      where: 'id = ?',
      whereArgs: [salesProductId],
    );

    if (result.isNotEmpty) {
      final currentQty = result.first['quantity'] as int;

      if (currentQty > 1) {
        await db.update(
          'sales_products',
          {'quantity': currentQty - 1},
          where: 'id = ?',
          whereArgs: [salesProductId],
        );
      } else {
        await db.delete(
          'sales_products',
          where: 'id = ?',
          whereArgs: [salesProductId],
        );
      }
    }
  }

  Future<void> deleteSale(int saleId) async {
    final db = await database;

    // Primero borrar los productos de la venta
    await db.delete(
      'sales_products',
      where: 'saleId = ?',
      whereArgs: [saleId],
    );

    // Luego borrar la venta
    await db.delete(
      'sales',
      where: 'id = ?',
      whereArgs: [saleId],
    );
  }

  Future<void> updateSaleProductQuantity({
    required int saleId,
    required int productId,
    required int newQuantity,
  }) async {
    final db = await database;
    await db.update(
      'sales_products',
      {'quantity': newQuantity},
      where: 'saleId = ? AND productId = ?',
      whereArgs: [saleId, productId],
    );
  }

  Future<void> deleteProductFromSale({
    required int saleId,
    required int productId,
  }) async {
    final db = await database;
    await db.delete(
      'sales_products',
      where: 'saleId = ? AND productId = ?',
      whereArgs: [saleId, productId],
    );
  }

  Future<void> removeOneProductFromSale({
    required int saleId,
    required int productId,
  }) async {
    final db = await database;

    // Obtener la cantidad actual
    final result = await db.query(
      'sales_products',
      where: 'saleId = ? AND productId = ?',
      whereArgs: [saleId, productId],
    );

    if (result.isNotEmpty) {
      final currentQty = result.first['quantity'] as int;

      if (currentQty > 1) {
        // Si hay más de una unidad, restamos 1
        await db.update(
          'sales_products',
          {'quantity': currentQty - 1},
          where: 'saleId = ? AND productId = ?',
          whereArgs: [saleId, productId],
        );
      } else {
        // Si hay solo una unidad, borramos el producto de la venta
        await db.delete(
          'sales_products',
          where: 'saleId = ? AND productId = ?',
          whereArgs: [saleId, productId],
        );
      }
    }
  }

  Future<void> updateSaleProductQuantityById({
    required int salesProductId,
    required int newQuantity,
  }) async {
    final db = await database;

    await db.update(
      'sales_products',
      {'quantity': newQuantity},
      where: 'id = ?',
      whereArgs: [salesProductId],
    );
  }

  Future<void> recalculateAndUpdateSaleTotal(int saleId) async {
    final db = await database;

    final totalResult = await db.rawQuery('''
      SELECT SUM(p.price * sp.quantity) as total
      FROM sales_products sp
      JOIN products p ON sp.productId = p.id
      WHERE sp.saleId = ?
    ''', [saleId]);

    final newTotal = totalResult.first['total'] ?? 0.0;

    await db.update(
      'sales',
      {'totalCost': newTotal},
      where: 'id = ?',
      whereArgs: [saleId],
    );
  }

  Future<void> addProductToSale({
    required int saleId,
    required int productId,
    int quantity = 1,
  }) async {
    final db = await database;

    // Verificamos si el producto ya está en la venta
    final result = await db.query(
      'sales_products',
      where: 'saleId = ? AND productId = ?',
      whereArgs: [saleId, productId],
    );

    if (result.isNotEmpty) {
      // Si ya existe, actualizamos la cantidad
      final currentQty = result.first['quantity'] as int;
      await db.update(
        'sales_products',
        {'quantity': currentQty + quantity},
        where: 'saleId = ? AND productId = ?',
        whereArgs: [saleId, productId],
      );
    } else {
      // Si no existe, insertamos un nuevo registro
      await db.insert('sales_products', {
        'saleId': saleId,
        'productId': productId,
        'quantity': quantity,
      });
    }

    // Recalculamos el total de la venta
    await recalculateSaleTotal(saleId);
  }

  // ────────────────────────────────
  // NUEVOS MÉTODOS: AUMENTOS
  // ────────────────────────────────

  /// Inserta un registro de aumento.
  /// El mapa `aumento` debe contener: product_id, name, old_price, new_price, percentage, date
Future<void> insertAumento({
  required int productId,
  required String name,
  required double oldPrice,
  required double newPrice,
  required double percentage,
}) async {
  final db = await database;
  await db.insert('aumentos', {
    'product_id': productId,
    'name': name,
    'old_price': oldPrice,
    'new_price': newPrice,
    'percentage': percentage,
    'date': DateTime.now().toIso8601String(),
  });
}


  /// Obtiene todos los aumentos. Si `productId` se pasa, filtra por ese producto.
  Future<List<Map<String, dynamic>>> getAumentos({int? productId}) async {
    final db = await database;
    if (productId != null) {
      return await db.query('aumentos',
          where: 'product_id = ?', whereArgs: [productId], orderBy: 'date DESC');
    } else {
      return await db.query('aumentos', orderBy: 'date DESC');
    }
  }

  Future<List<Map<String, dynamic>>> getAumentosBySupplier(int supplierId) async {
    final db = await database;
    return await db.query(
      'aumentos',
      where: 'product_id IN (SELECT id FROM products WHERE supplier_id = ?)',
      whereArgs: [supplierId],
    );
  }

  Future<Map<String, dynamic>?> getProductById(int id) async {
  final db = await database;
  final result = await db.query('products', where: 'id = ?', whereArgs: [id]);
  return result.isNotEmpty ? result.first : null;
}


Future<void> mergeSuppliers(int keepId, int removeId) async {
  final db = await database;

  // Reasignar todos los productos del proveedor eliminado al proveedor que se mantiene
  await db.update(
    'products',
    {'supplier_id': keepId},
    where: 'supplier_id = ?',
    whereArgs: [removeId],
  );

  // Eliminar el proveedor duplicado
  await db.delete(
    'suppliers',
    where: 'id = ?',
    whereArgs: [removeId],
  );
}



}
