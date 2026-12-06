import 'package:repsystem/mysql_direct_service.dart';
import 'dart:developer';

class POSService {
  static final POSService _instance = POSService._internal();
  factory POSService() => _instance;
  POSService._internal();

  final MySQLDirectService _db = MySQLDirectService();

  // ============================================================
  // PRODUCTOS
  // ============================================================

  Future<List<Map<String, dynamic>>> getProducts({String? search}) async {
    try {
      String sql;
      if (search != null && search.isNotEmpty) {
        sql = "SELECT * FROM pos_products WHERE isActive = 1 AND (name LIKE '%$search%' OR barcode LIKE '%$search%' OR category LIKE '%$search%') ORDER BY name ASC";
      } else {
        sql = "SELECT * FROM pos_products WHERE isActive = 1 ORDER BY category ASC, name ASC";
      }
      return await _db.query(sql);
    } catch (e) {
      log("Error loading POS products: $e");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getProductsByCategory() async {
    try {
      final results = await _db.query(
        "SELECT * FROM pos_products WHERE isActive = 1 ORDER BY category ASC, name ASC"
      );
      // Agrupar por categoría
      final Map<String, List<Map<String, dynamic>>> grouped = {};
      for (var p in results) {
        final cat = p['category']?.toString() ?? 'General';
        grouped.putIfAbsent(cat, () => []).add(p);
      }
      // Convertir a lista plana con separadores de categoría
      final List<Map<String, dynamic>> flatList = [];
      for (var entry in grouped.entries) {
        flatList.add({'isCategory': true, 'category': entry.key});
        flatList.addAll(entry.value);
      }
      return flatList;
    } catch (e) {
      log("Error loading products by category: $e");
      return [];
    }
  }

  // ============================================================
  // CLIENTES
  // ============================================================

  Future<List<Map<String, dynamic>>> searchClients(String query) async {
    try {
      return await _db.query(
        "SELECT clientId, firstName, lastName, primaryPhone, email FROM clients "
        "WHERE isActive = 1 AND (firstName LIKE '%$query%' OR lastName LIKE '%$query%' "
        "OR primaryPhone LIKE '%$query%' OR email LIKE '%$query%') "
        "ORDER BY firstName ASC LIMIT 20"
      );
    } catch (e) {
      log("Error searching clients: $e");
      return [];
    }
  }

  Future<Map<String, dynamic>?> createClient({
    required String firstName,
    required String lastName,
    String? email,
    required String primaryPhone,
    String? address,
  }) async {
    try {
      final clientId = "POS-${DateTime.now().millisecondsSinceEpoch}";
      await _db.query(
        "INSERT INTO clients (clientId, firstName, lastName, email, primaryPhone, addressc, isActive, createdAt, updatedAt) "
        "VALUES ('$clientId', '$firstName', '$lastName', '${email ?? ''}', '$primaryPhone', '${address ?? ''}', 1, NOW(), NOW())"
      );
      return {
        'clientId': clientId,
        'firstName': firstName,
        'lastName': lastName,
        'email': email ?? '',
        'primaryPhone': primaryPhone,
      };
    } catch (e) {
      log("Error creating client: $e");
      return null;
    }
  }

  // ============================================================
  // SALDOS PREPAGO (Client Balances & Top Ups)
  // ============================================================

  Future<double> getClientBalance(String clientId) async {
    try {
      final result = await _db.query(
        "SELECT currentBalance FROM pos_client_balances WHERE clientId = '$clientId'"
      );
      if (result.isNotEmpty) {
        return double.tryParse(result.first['currentBalance'].toString()) ?? 0.0;
      }
      return 0.0;
    } catch (e) {
      log("Error fetching balance: $e");
      return 0.0;
    }
  }

  Future<bool> topUpBalance({
    required String clientId,
    required String clientName,
    required double amount,
    required String paymentMethod,
    String? reference,
  }) async {
    try {
      // Generar número de recibo
      final receiptNumber = "TOP-${DateTime.now().millisecondsSinceEpoch}";

      // Insertar recarga
      await _db.query(
        "INSERT INTO pos_top_ups (clientId, clientName, amount, paymentMethod, reference, receiptNumber, createdAt) "
        "VALUES ('$clientId', '$clientName', $amount, '$paymentMethod', '${reference ?? ''}', '$receiptNumber', NOW())"
      );

      // Actualizar o insertar balance
      final existing = await _db.query(
        "SELECT balanceId FROM pos_client_balances WHERE clientId = '$clientId'"
      );
      if (existing.isNotEmpty) {
        await _db.query(
          "UPDATE pos_client_balances SET currentBalance = currentBalance + $amount, updatedAt = NOW() WHERE clientId = '$clientId'"
        );
      } else {
        await _db.query(
          "INSERT INTO pos_client_balances (clientId, currentBalance, updatedAt) VALUES ('$clientId', $amount, NOW())"
        );
      }

      return true;
    } catch (e) {
      log("Error processing top up: $e");
      return false;
    }
  }

  Future<bool> deductFromBalance(String clientId, double amount) async {
    try {
      final balance = await getClientBalance(clientId);
      if (balance < amount) return false;

      await _db.query(
        "UPDATE pos_client_balances SET currentBalance = currentBalance - $amount, updatedAt = NOW() WHERE clientId = '$clientId'"
      );
      return true;
    } catch (e) {
      log("Error deducting from balance: $e");
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getTopUpHistory({String? clientId, int limit = 50}) async {
    try {
      String sql = "SELECT * FROM pos_top_ups";
      if (clientId != null) {
        sql += " WHERE clientId = '$clientId'";
      }
      sql += " ORDER BY createdAt DESC LIMIT $limit";
      return await _db.query(sql);
    } catch (e) {
      log("Error loading top up history: $e");
      return [];
    }
  }

  // ============================================================
  // VENTAS (Sales)
  // ============================================================

  Future<String?> createSale({
    String? clientId,
    String? clientName,
    required List<Map<String, dynamic>> items,
    required double subtotal,
    required double discount,
    required double total,
    required String paymentMethod,
    String? paymentReference,
    bool useBalance = false,
  }) async {
    try {
      final invoiceNumber = "INV-${DateTime.now().millisecondsSinceEpoch}";
      final receiptNumber = "RCP-${DateTime.now().millisecondsSinceEpoch}";

      // Insertar cabecera de venta
      await _db.query(
        "INSERT INTO pos_sales (invoiceNumber, receiptNumber, clientId, clientName, subtotal, discount, total, "
        "paymentMethod, paymentReference, status, createdAt) VALUES "
        "('$invoiceNumber', '$receiptNumber', '${clientId ?? ''}', '${clientName ?? 'Venta Rápida'}', "
        "$subtotal, $discount, $total, '$paymentMethod', '${paymentReference ?? ''}', 'completed', NOW())"
      );

      // Obtener el ID de la venta insertada
      final saleResult = await _db.query(
        "SELECT saleId FROM pos_sales WHERE invoiceNumber = '$invoiceNumber' LIMIT 1"
      );
      if (saleResult.isEmpty) return null;
      final saleId = saleResult.first['saleId'].toString();

      // Insertar items de la venta
      for (var item in items) {
        final productId = item['productId']?.toString() ?? '0';
        final productName = item['name']?.toString() ?? item['productName']?.toString() ?? '';
        final qty = double.tryParse(item['quantity'].toString()) ?? 1;
        final price = double.tryParse(item['price'].toString()) ?? 0;
        final sub = qty * price;
        await _db.query(
          "INSERT INTO pos_sale_items (saleId, productId, productName, quantity, unitPrice, subtotal) VALUES "
          "($saleId, $productId, '$productName', $qty, $price, $sub)"
        );
      }

      // Si usó saldo prepago, deducir
      if (useBalance && clientId != null) {
        await deductFromBalance(clientId, total);
      }

      // Registrar pago
      await _db.query(
        "INSERT INTO pos_payments (saleId, amount, method, reference, createdAt) VALUES "
        "($saleId, $total, '$paymentMethod', '${paymentReference ?? ''}', NOW())"
      );

      return saleId;
    } catch (e) {
      log("Error creating sale: $e");
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getSales({int limit = 50, String? clientId}) async {
    try {
      String sql = "SELECT s.*, c.firstName, c.lastName FROM pos_sales s "
                   "LEFT JOIN clients c ON s.clientId = c.clientId";
      if (clientId != null) {
        sql += " WHERE s.clientId = '$clientId'";
      }
      sql += " ORDER BY s.createdAt DESC LIMIT $limit";
      return await _db.query(sql);
    } catch (e) {
      log("Error loading sales: $e");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getSaleItems(int saleId) async {
    try {
      return await _db.query(
        "SELECT * FROM pos_sale_items WHERE saleId = $saleId ORDER BY saleItemId ASC"
      );
    } catch (e) {
      log("Error loading sale items: $e");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getTodaySales() async {
    try {
      return await _db.query(
        "SELECT COUNT(*) as count, COALESCE(SUM(total), 0) as total FROM pos_sales "
        "WHERE DATE(createdAt) = CURDATE() AND status = 'completed'"
      );
    } catch (e) {
      log("Error loading today sales: $e");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getTodayTopUps() async {
    try {
      return await _db.query(
        "SELECT COUNT(*) as count, COALESCE(SUM(amount), 0) as total FROM pos_top_ups "
        "WHERE DATE(createdAt) = CURDATE()"
      );
    } catch (e) {
      log("Error loading today top ups: $e");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getRecentSales(int limit) async {
    try {
      return await _db.query(
        "SELECT s.saleId, s.invoiceNumber, s.clientName, s.total, s.paymentMethod, s.createdAt, "
        "c.firstName, c.lastName FROM pos_sales s "
        "LEFT JOIN clients c ON s.clientId = c.clientId "
        "WHERE s.status = 'completed' ORDER BY s.createdAt DESC LIMIT $limit"
      );
    } catch (e) {
      log("Error loading recent sales: $e");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getTopBalanceClients(int limit) async {
    try {
      return await _db.query(
        "SELECT b.clientId, b.currentBalance, c.firstName, c.lastName, c.primaryPhone "
        "FROM pos_client_balances b "
        "JOIN clients c ON b.clientId = c.clientId "
        "WHERE b.currentBalance > 0 ORDER BY b.currentBalance DESC LIMIT $limit"
      );
    } catch (e) {
      log("Error loading top balance clients: $e");
      return [];
    }
  }
}