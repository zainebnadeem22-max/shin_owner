class OrderItem {
  final String? id;
  final String? orderId;

  final String productName;
  final int quantity;
  final double unitPrice;

  final String? bowlSize;
  final String? broth;
  final String? flavor;

  final List<String> toppings;

  OrderItem({
    this.id,
    this.orderId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    this.bowlSize,
    this.broth,
    this.flavor,
    this.toppings = const [],
  });

  // ============================================================
  // TOTAL
  // ============================================================

  double get totalPrice =>
      unitPrice * quantity;

  // ============================================================
  // FROM SUPABASE
  // ============================================================

  factory OrderItem.fromMap(
    Map<String, dynamic> map,
  ) {
    return OrderItem(
      id:
          map['id']?.toString(),

      orderId:
          map['order_id']?.toString(),

      productName:
          map['product_name']?.toString() ??
              'Custom Bowl',

      quantity:
          _toInt(map['quantity']),

      unitPrice:
          _toDouble(map['unit_price']),

      bowlSize:
          _nullableString(
        map['bowl_size'],
      ),

      broth:
          _nullableString(
        map['broth'],
      ),

      flavor:
          _nullableString(
        map['flavor'],
      ),

      toppings:
          _parseToppings(
        map['toppings'],
      ),
    );
  }

  // ============================================================
  // TO MAP
  // ============================================================

  Map<String, dynamic> toMap() {
    return {
      if (id != null)
        'id': id,

      if (orderId != null)
        'order_id': orderId,

      'product_name':
          productName,

      'quantity':
          quantity,

      'unit_price':
          unitPrice,

      if (bowlSize != null)
        'bowl_size': bowlSize,

      if (broth != null)
        'broth': broth,

      if (flavor != null)
        'flavor': flavor,

      'toppings':
          toppings,
    };
  }

  // ============================================================
  // STRING
  // ============================================================

  static String? _nullableString(
    dynamic value,
  ) {
    if (value == null) {
      return null;
    }

    final text =
        value.toString().trim();

    if (text.isEmpty ||
        text.toLowerCase() == 'null') {
      return null;
    }

    return text;
  }

  // ============================================================
  // TOPPINGS
  // ============================================================

  static List<String> _parseToppings(
    dynamic value,
  ) {
    if (value == null) {
      return [];
    }

    if (value is List) {
      return value
          .map(
            (e) => e.toString().trim(),
          )
          .where(
            (e) =>
                e.isNotEmpty &&
                e.toLowerCase() !=
                    'null',
          )
          .toList();
    }

    final text =
        value.toString().trim();

    if (text.isEmpty ||
        text.toLowerCase() == 'null' ||
        text == '[]') {
      return [];
    }

    return [text];
  }

  // ============================================================
  // INT
  // ============================================================

  static int _toInt(
    dynamic value,
  ) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  // ============================================================
  // DOUBLE
  // ============================================================

  static double _toDouble(
    dynamic value,
  ) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }
}