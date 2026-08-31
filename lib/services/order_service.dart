import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order.dart';
import '../models/order_item.dart';

class OrderService {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // GET ALL ORDERS
  // ============================================================

  Future<List<Order>> getOrders() async {
    final response = await _supabase
        .from('orders')
        .select()
        .order(
          'created_at',
          ascending: false,
        );

    final List<Order> orders = [];

    for (final item in response) {
      final map =
          Map<String, dynamic>.from(item);

      final orderId =
          map['id']?.toString() ?? '';

      final items =
          await getOrderItems(orderId);

      orders.add(
        Order.fromMap(
          map,
          items: items,
        ),
      );
    }

    return orders;
  }

  // ============================================================
  // GET SINGLE ORDER
  // ============================================================

  Future<Order?> getOrderById(
    String orderId,
  ) async {
    final response = await _supabase
        .from('orders')
        .select()
        .eq('id', orderId)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    final items =
        await getOrderItems(orderId);

    return Order.fromMap(
      Map<String, dynamic>.from(
        response,
      ),
      items: items,
    );
  }

  // ============================================================
  // GET ORDER ITEMS
  // ============================================================

  Future<List<OrderItem>> getOrderItems(
    String orderId,
  ) async {
    final response = await _supabase
        .from('order_items')
        .select()
        .eq('order_id', orderId)
        .order(
          'created_at',
          ascending: true,
        );

    return (response as List)
        .map(
          (item) => OrderItem.fromMap(
            Map<String, dynamic>.from(
              item,
            ),
          ),
        )
        .toList();
  }

  // ============================================================
  // UPDATE ORDER STATUS
  // ============================================================

  Future<Order> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    final response = await _supabase
        .from('orders')
        .update({
          'status': status,
          'updated_at':
              DateTime.now()
                  .toIso8601String(),
        })
        .eq('id', orderId)
        .select()
        .single();

    final items =
        await getOrderItems(orderId);

    return Order.fromMap(
      Map<String, dynamic>.from(
        response,
      ),
      items: items,
    );
  }

  // ============================================================
  // DELETE ORDER
  // ============================================================

  Future<void> deleteOrder(
    String orderId,
  ) async {
    await _supabase
        .from('orders')
        .delete()
        .eq('id', orderId);
  }

  // ============================================================
  // GET ORDERS BY STATUS
  // ============================================================

  Future<List<Order>> getOrdersByStatus(
    String status,
  ) async {
    final response = await _supabase
        .from('orders')
        .select()
        .eq('status', status)
        .order(
          'created_at',
          ascending: false,
        );

    final List<Order> orders = [];

    for (final item in response) {
      final map =
          Map<String, dynamic>.from(item);

      final orderId =
          map['id']?.toString() ?? '';

      final items =
          await getOrderItems(orderId);

      orders.add(
        Order.fromMap(
          map,
          items: items,
        ),
      );
    }

    return orders;
  }

  // ============================================================
  // ORDER COUNTS
  // ============================================================

  Future<int> getOrderCount() async {
    final response = await _supabase
        .from('orders')
        .select('id');

    return (response as List).length;
  }

  // ============================================================
  // REAL-TIME ORDER STREAM
  // ============================================================

  Stream<List<Order>> watchOrders() {
    return _supabase
        .from('orders')
        .stream(
          primaryKey: ['id'],
        )
        .order(
          'created_at',
          ascending: false,
        )
        .asyncMap(
      (rows) async {
        final List<Order> orders = [];

        for (final row in rows) {
          final map =
              Map<String, dynamic>.from(
            row,
          );

          final orderId =
              map['id']?.toString() ?? '';

          final items =
              await getOrderItems(
            orderId,
          );

          orders.add(
            Order.fromMap(
              map,
              items: items,
            ),
          );
        }

        return orders;
      },
    );
  }
}