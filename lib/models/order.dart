import 'order_item.dart';

class Order {
  final String id;
  final String? userId;
  final double totalAmount;
  final String status;
  final String? deliveryAddress;
  final String? phone;

  // Payment information stored in orders.notes
  final String? notes;

  // Customer's additional instructions
  final String? orderNotes;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  final List<OrderItem> items;

  Order({
    required this.id,
    this.userId,
    required this.totalAmount,
    required this.status,
    this.deliveryAddress,
    this.phone,
    this.notes,
    this.orderNotes,
    this.createdAt,
    this.updatedAt,
    this.items = const [],
  });

  // ============================================================
  // FROM SUPABASE
  // ============================================================

  factory Order.fromMap(
    Map<String, dynamic> map, {
    List<OrderItem> items = const [],
  }) {
    return Order(
      id: map['id']?.toString() ?? '',

      userId: map['user_id']?.toString(),

      totalAmount: _toDouble(
        map['total_amount'],
      ),

      status:
          map['status']?.toString() ?? 'pending',

      deliveryAddress:
          map['delivery_address']?.toString(),

      phone:
          map['phone']?.toString(),

      notes:
          map['notes']?.toString(),

      orderNotes:
          map['order_notes']?.toString(),

      createdAt:
          _toDateTime(map['created_at']),

      updatedAt:
          _toDateTime(map['updated_at']),

      items: List<OrderItem>.from(items),
    );
  }

  // ============================================================
  // TO MAP
  // ============================================================

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'total_amount': totalAmount,
      'status': status,
      'delivery_address': deliveryAddress,
      'phone': phone,
      'notes': notes,
      'order_notes': orderNotes,
      'created_at':
          createdAt?.toIso8601String(),
      'updated_at':
          updatedAt?.toIso8601String(),
    };
  }

  // ============================================================
  // COPY WITH
  // ============================================================

  Order copyWith({
    String? id,
    String? userId,
    double? totalAmount,
    String? status,
    String? deliveryAddress,
    String? phone,
    String? notes,
    String? orderNotes,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<OrderItem>? items,
  }) {
    return Order(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      totalAmount:
          totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      deliveryAddress:
          deliveryAddress ?? this.deliveryAddress,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
      orderNotes:
          orderNotes ?? this.orderNotes,
      createdAt:
          createdAt ?? this.createdAt,
      updatedAt:
          updatedAt ?? this.updatedAt,
      items: items ?? this.items,
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================

  static double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value?.toString() ?? '',
        ) ??
        0.0;
  }

  static DateTime? _toDateTime(
    dynamic value,
  ) {
    if (value == null) {
      return null;
    }

    try {
      return DateTime.parse(
        value.toString(),
      );
    } catch (_) {
      return null;
    }
  }
}