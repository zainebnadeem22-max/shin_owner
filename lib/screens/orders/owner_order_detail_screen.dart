import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OwnerOrderDetailScreen extends StatefulWidget {
  final Map<String, dynamic> order;

  const OwnerOrderDetailScreen({
    super.key,
    required this.order,
  });

  @override
  State<OwnerOrderDetailScreen> createState() =>
      _OwnerOrderDetailScreenState();
}

class _OwnerOrderDetailScreenState
    extends State<OwnerOrderDetailScreen> {
  // ============================================================
  // COLORS
  // ============================================================

  static const Color black = Color(0xFF090909);
  static const Color cardBlack = Color(0xFF151515);
  static const Color orange = Color(0xFFFF6A00);
  static const Color white = Colors.white;
  static const Color grey = Color(0xFF9E9E9E);
  static const Color border = Color(0xFF292929);

  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // STATE
  // ============================================================

  bool isLoadingItems = true;
  bool isUpdatingStatus = false;

  List<Map<String, dynamic>> orderItems = [];
String customerName = 'Customer';
  late String currentStatus;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    currentStatus =
        _normalizeStatus(
      widget.order['status']?.toString(),
    );

    _loadOrderItems();
    _loadCustomerProfile();
  }

  // ============================================================
  // LOAD ORDER ITEMS
  // ============================================================

  Future<void> _loadOrderItems() async {
  try {
    final orderId = widget.order['id']?.toString();

    if (orderId == null || orderId.isEmpty) {
      throw Exception('Invalid order ID.');
    }

    debugPrint('================================');
    debugPrint('LOADING ORDER ITEMS');
    debugPrint('ORDER ID: $orderId');

    final response = await _supabase
        .from('order_items')
        .select('''
          id,
          order_id,
          product_id,
          product_name,
          image,
          quantity,
          unit_price,
          bowl_size,
          broth,
          flavor,
          toppings
        ''')
        .eq('order_id', orderId);

    debugPrint('ORDER ITEMS RESPONSE: $response');
    debugPrint('ITEM COUNT: ${response.length}');

    if (!mounted) return;

    setState(() {
      orderItems = List<Map<String, dynamic>>.from(response);
      isLoadingItems = false;
    });
  } catch (e) {
    debugPrint('================================');
    debugPrint('ORDER ITEMS ERROR: $e');
    debugPrint('================================');

    if (!mounted) return;

    setState(() {
      orderItems = [];
      isLoadingItems = false;
    });

    _showMessage(
      'Could not load order items: $e',
      isError: true,
    );
  }
}
// ============================================================
// LOAD CUSTOMER PROFILE
// ============================================================
Future<void> _loadCustomerProfile() async {
  try {
    final userId = widget.order['user_id']?.toString();

    if (userId == null || userId.isEmpty) {
      return;
    }

    final response = await _supabase
        .from('profiles')
        .select('full_name')
        .eq('id', userId)
        .limit(1);

    if (!mounted) return;

    if (response.isNotEmpty) {
      final name = response[0]['full_name']?.toString().trim();

      if (name != null && name.isNotEmpty) {
        setState(() {
          customerName = name;
        });
      }
    }
  } catch (e) {
    debugPrint('CUSTOMER NAME ERROR: $e');
  }
}
  // ============================================================
  // UPDATE STATUS
  // ============================================================

  Future<void> _updateStatus(
    String newStatus,
  ) async {
    if (newStatus == currentStatus) {
      return;
    }

    if (isUpdatingStatus) {
      return;
    }

    setState(() {
      isUpdatingStatus = true;
    });

    try {
      final orderId =
          widget.order['id']?.toString();

      if (orderId == null || orderId.isEmpty) {
        throw Exception(
          'Invalid order ID.',
        );
      }

      debugPrint(
        'UPDATING ORDER: $orderId',
      );

      debugPrint(
        'NEW STATUS: $newStatus',
      );

      // IMPORTANT:
      // Do NOT use .single() here.
      // .maybeSingle() prevents PGRST116.
      final response = await _supabase
          .from('orders')
          .update({
            'status': newStatus,
            'updated_at':
                DateTime.now()
                    .toIso8601String(),
          })
          .eq('id', orderId)
          .select(
            'id, status, updated_at',
          )
          .maybeSingle();

      debugPrint(
        'STATUS UPDATE RESPONSE: $response',
      );

      if (response == null) {
        throw Exception(
          'No order was updated. '
          'Check order ID and RLS policies.',
        );
      }

      final updatedStatus =
          response['status']?.toString() ??
              newStatus;

      if (!mounted) return;

      setState(() {
        currentStatus =
            _normalizeStatus(
          updatedStatus,
        );

        widget.order['status'] =
            currentStatus;

        if (response['updated_at'] != null) {
          widget.order['updated_at'] =
              response['updated_at'];
        }
      });

      _showMessage(
        'Order status updated to '
        '${_formatStatus(currentStatus)}.',
      );
    } catch (e) {
      debugPrint(
        'STATUS UPDATE ERROR: $e',
      );

      if (!mounted) return;

      _showMessage(
        'Could not update order status.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          isUpdatingStatus = false;
        });
      }
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final String orderId =
        widget.order['id']?.toString() ?? '';

    final String total =
        _formatMoney(
      widget.order['total_amount'],
    );

    final String address =
        widget.order['delivery_address']
                ?.toString() ??
            'No address';

    final String phone =
        widget.order['phone']?.toString() ??
            'No phone';

  
    final String createdAt =
        _formatDate(
      widget.order['created_at'],
    );

    return Scaffold(
      backgroundColor: black,

      appBar: AppBar(
        backgroundColor: black,
        elevation: 0,

        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: white,
          ),
        ),

        title: Text(
          'ORDER #${_shortId(orderId)}',
          style: const TextStyle(
            color: white,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: .6,
          ),
        ),
      ),

      body: SingleChildScrollView(
        physics:
            const BouncingScrollPhysics(),

        padding:
            const EdgeInsets.fromLTRB(
          18,
          8,
          18,
          35,
        ),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _statusHeader(),

            const SizedBox(height: 20),

            const Text(
              'CUSTOMER & DELIVERY',
              style: TextStyle(
                color: white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: .8,
              ),
            ),

            const SizedBox(height: 12),

         _customerCard(
  address: address,
  phone: phone,
  createdAt: createdAt,
),

            const SizedBox(height: 25),

            const Text(
              'ORDER ITEMS',
              style: TextStyle(
                color: white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: .8,
              ),
            ),

            const SizedBox(height: 12),

            _itemsSection(),

            const SizedBox(height: 25),

            _totalCard(total),

            const SizedBox(height: 25),

            const Text(
              'UPDATE ORDER STATUS',
              style: TextStyle(
                color: white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: .8,
              ),
            ),

            const SizedBox(height: 12),

            _statusSelector(),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                onPressed:
                    isUpdatingStatus
                        ? null
                        : () {
                            Navigator.pop(
                              context,
                            );
                          },
                style:
                    OutlinedButton.styleFrom(
                  side: const BorderSide(
                    color: border,
                  ),
                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(
                      14,
                    ),
                  ),
                ),
                child: const Text(
                  'BACK TO ORDERS',
                  style: TextStyle(
                    color: white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // STATUS HEADER
  // ============================================================

  Widget _statusHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: cardBlack,
        borderRadius:
            BorderRadius.circular(18),
        border: Border.all(
          color: border,
        ),
      ),

      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,

            decoration: BoxDecoration(
              color:
                  orange.withOpacity(.12),
              borderRadius:
                  BorderRadius.circular(14),
            ),

            child: const Icon(
              Icons.receipt_long_rounded,
              color: orange,
              size: 25,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  'CURRENT STATUS',
                  style: TextStyle(
                    color: grey,
                    fontSize: 9,
                    fontWeight:
                        FontWeight.w700,
                    letterSpacing: .6,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  _formatStatus(
                    currentStatus,
                  ).toUpperCase(),

                  style:
                      const TextStyle(
                    color: orange,
                    fontSize: 16,
                    fontWeight:
                        FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),

          if (isUpdatingStatus)
            const SizedBox(
              width: 20,
              height: 20,
              child:
                  CircularProgressIndicator(
                strokeWidth: 2,
                color: orange,
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // CUSTOMER CARD
  // ============================================================

 Widget _customerCard({
  required String address,
  required String phone,
  required String createdAt,
}) {
  final String payment =
      _extractPaymentMethod(
    widget.order['notes'],
  );

  final String customerNotes =
      widget.order['order_notes']
              ?.toString()
              .trim() ??
          '';

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),

    decoration: BoxDecoration(
      color: cardBlack,
      borderRadius:
          BorderRadius.circular(17),
      border: Border.all(
        color: border,
      ),
    ),

    child: Column(
  children: [
    _infoRow(
      icon: Icons.person_outline_rounded,
      title: 'Customer Name',
      value: customerName,
    ),

    const SizedBox(height: 14),

    _infoRow(
      icon: Icons.phone_outlined,
      title: 'Phone',
      value: phone,
    ),

        const SizedBox(height: 14),

        _infoRow(
          icon:
              Icons.location_on_outlined,
          title: 'Delivery Address',
          value: address,
        ),

        const SizedBox(height: 14),

        _infoRow(
          icon:
              Icons.access_time_rounded,
          title: 'Order Date',
          value: createdAt,
        ),

        const SizedBox(height: 14),

        _infoRow(
          icon:
              Icons.payments_outlined,
          title: 'Payment',
          value: payment,
        ),

        if (customerNotes.isNotEmpty) ...[
          const SizedBox(height: 14),

          _infoRow(
            icon: Icons.notes_rounded,
            title: 'Customer Notes',
            value: customerNotes,
          ),
        ],
      ],
    ),
  );
}
String _extractPaymentMethod(
  dynamic value,
) {
  final notes =
      value?.toString().trim() ?? '';

  if (notes.isEmpty) {
    return 'Cash on Delivery';
  }

  final lower =
      notes.toLowerCase();

  if (!lower.contains('payment:')) {
    return notes;
  }

  return notes
      .split(':')
      .skip(1)
      .join(':')
      .trim()
      .isEmpty
      ? 'Cash on Delivery'
      : notes
          .split(':')
          .skip(1)
          .join(':')
          .trim();
}
  // ============================================================
  // INFO ROW
  // ============================================================

  Widget _infoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Icon(
          icon,
          color: orange,
          size: 19,
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style:
                    const TextStyle(
                  color: grey,
                  fontSize: 9,
                  fontWeight:
                      FontWeight.w700,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                value,
                style:
                    const TextStyle(
                  color: white,
                  fontSize: 12,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // ITEMS SECTION
  // ============================================================

  Widget _itemsSection() {
    if (isLoadingItems) {
      return Container(
        width: double.infinity,
        padding:
            const EdgeInsets.symmetric(
          vertical: 35,
        ),

        decoration: BoxDecoration(
          color: cardBlack,
          borderRadius:
              BorderRadius.circular(17),
          border: Border.all(
            color: border,
          ),
        ),

        child: const Center(
          child:
              CircularProgressIndicator(
            color: orange,
          ),
        ),
      );
    }

    if (orderItems.isEmpty) {
      return Container(
        width: double.infinity,
        padding:
            const EdgeInsets.symmetric(
          vertical: 35,
          horizontal: 20,
        ),

        decoration: BoxDecoration(
          color: cardBlack,
          borderRadius:
              BorderRadius.circular(17),
          border: Border.all(
            color: border,
          ),
        ),

        child: const Column(
          children: [
            Icon(
              Icons.inventory_2_outlined,
              color: Colors.white24,
              size: 42,
            ),

            SizedBox(height: 10),

            Text(
              'No order items found.',
              style: TextStyle(
                color: grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: orderItems
          .asMap()
          .entries
          .map(
            (entry) =>
                _orderItemCard(
              entry.value,
              entry.key,
            ),
          )
          .toList(),
    );
  }

  // ============================================================
  // ORDER ITEM CARD
  // ============================================================

  Widget _orderItemCard(
    Map<String, dynamic> item,
    int index,
  ) {
    final String name =
        item['product_name']
                ?.toString() ??
            'Custom Bowl';

    final int quantity =
        _toInt(item['quantity']);

    final double unitPrice =
        _toDouble(
      item['unit_price'],
    );

    final String? bowlSize =
        _cleanNullable(
      item['bowl_size'],
    );

    final String? broth =
        _cleanNullable(
      item['broth'],
    );

    final String? flavor =
        _cleanNullable(
      item['flavor'],
    );

    final String? toppings =
        _formatToppings(
      item['toppings'],
    );

    return Container(
      width: double.infinity,

      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: cardBlack,
        borderRadius:
            BorderRadius.circular(17),
        border: Border.all(
          color: border,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Container(
                width: 38,
                height: 38,

                decoration: BoxDecoration(
                  color:
                      orange.withOpacity(.12),
                  borderRadius:
                      BorderRadius.circular(
                    11,
                  ),
                ),

                child: Center(
                  child: Text(
                    '${index + 1}',
                    style:
                        const TextStyle(
                      color: orange,
                      fontSize: 13,
                      fontWeight:
                          FontWeight.w900,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      name,
                      style:
                          const TextStyle(
                        color: white,
                        fontSize: 14,
                        fontWeight:
                            FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'Quantity: $quantity',
                      style:
                          const TextStyle(
                        color: grey,
                        fontSize: 10,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      'Unit price: Rs. '
                      '${unitPrice.toStringAsFixed(0)}',
                      style:
                          const TextStyle(
                        color: grey,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),

              Text(
                'Rs. '
                '${(unitPrice * quantity).toStringAsFixed(0)}',
                style:
                    const TextStyle(
                  color: orange,
                  fontSize: 14,
                  fontWeight:
                      FontWeight.w900,
                ),
              ),
            ],
          ),

          if (_hasValue(bowlSize) ||
              _hasValue(broth) ||
              _hasValue(flavor) ||
              _hasValue(toppings)) ...[
            const SizedBox(height: 15),

            const Divider(
              color: border,
              height: 1,
            ),

            const SizedBox(height: 14),

            const Text(
              'CUSTOMIZATION',
              style: TextStyle(
                color: grey,
                fontSize: 9,
                fontWeight:
                    FontWeight.w900,
                letterSpacing: .7,
              ),
            ),

            const SizedBox(height: 9),

            if (_hasValue(bowlSize))
              _customizationRow(
                'Bowl Size',
                bowlSize!,
              ),

            if (_hasValue(broth))
              _customizationRow(
                'Broth',
                broth!,
              ),

            if (_hasValue(flavor))
              _customizationRow(
                'Flavor',
                flavor!,
              ),

            if (_hasValue(toppings))
              _customizationRow(
                'Toppings',
                toppings!,
              ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // CUSTOMIZATION ROW
  // ============================================================

  Widget _customizationRow(
    String title,
    String value,
  ) {
    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 7,
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          SizedBox(
            width: 85,

            child: Text(
              title,
              style:
                  const TextStyle(
                color: grey,
                fontSize: 10,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,
              style:
                  const TextStyle(
                color: white,
                fontSize: 10,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TOTAL CARD
  // ============================================================

  Widget _totalCard(
    String total,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),

      decoration: BoxDecoration(
        color: cardBlack,
        borderRadius:
            BorderRadius.circular(17),
        border: Border.all(
          color: border,
        ),
      ),

      child: Row(
        children: [
          const Icon(
            Icons.payments_outlined,
            color: orange,
            size: 23,
          ),

          const SizedBox(width: 12),

          const Expanded(
            child: Text(
              'TOTAL AMOUNT',
              style: TextStyle(
                color: white,
                fontSize: 12,
                fontWeight:
                    FontWeight.w900,
              ),
            ),
          ),

          Text(
            'Rs. $total',
            style:
                const TextStyle(
              color: orange,
              fontSize: 20,
              fontWeight:
                  FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STATUS SELECTOR
  // ============================================================

  Widget _statusSelector() {
    const statuses = [
      'pending',
      'confirmed',
      'preparing',
      'out_for_delivery',
      'delivered',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: cardBlack,
        borderRadius:
            BorderRadius.circular(17),
        border: Border.all(
          color: border,
        ),
      ),

      child: Column(
        children: statuses
            .asMap()
            .entries
            .map(
              (entry) {
                final status =
                    entry.value;

                final bool selected =
                    currentStatus ==
                        status;

                final bool isLast =
                    entry.key ==
                        statuses.length -
                            1;

                return GestureDetector(
                  onTap:
                      isUpdatingStatus
                          ? null
                          : () {
                              _confirmStatusChange(
                                status,
                              );
                            },

                  child:
                      AnimatedContainer(
                    duration:
                        const Duration(
                      milliseconds: 180,
                    ),

                    margin:
                        EdgeInsets.only(
                      bottom:
                          isLast ? 0 : 8,
                    ),

                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 13,
                      vertical: 12,
                    ),

                    decoration:
                        BoxDecoration(
                      color: selected
                          ? orange
                              .withOpacity(
                              .12,
                            )
                          : black,

                      borderRadius:
                          BorderRadius
                              .circular(
                        12,
                      ),

                      border: Border.all(
                        color: selected
                            ? orange
                            : border,
                      ),
                    ),

                    child: Row(
                      children: [
                        Icon(
                          _statusIcon(
                            status,
                          ),
                          color: selected
                              ? orange
                              : grey,
                          size: 19,
                        ),

                        const SizedBox(
                          width: 11,
                        ),

                        Expanded(
                          child: Text(
                            _formatStatus(
                              status,
                            ),
                            style:
                                TextStyle(
                              color:
                                  selected
                                      ? white
                                      : grey,
                              fontSize: 11,
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                        ),

                        if (selected)
                          const Icon(
                            Icons
                                .check_circle_rounded,
                            color: orange,
                            size: 19,
                          ),
                      ],
                    ),
                  ),
                );
              },
            )
            .toList(),
      ),
    );
  }

  // ============================================================
  // CONFIRM STATUS CHANGE
  // ============================================================

  void _confirmStatusChange(
    String newStatus,
  ) {
    if (newStatus == currentStatus ||
        isUpdatingStatus) {
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardBlack,

          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              18,
            ),
          ),

          title: const Text(
            'Update Status?',
            style: TextStyle(
              color: white,
              fontWeight:
                  FontWeight.w900,
            ),
          ),

          content: Text(
            'Change order status to '
            '"${_formatStatus(newStatus)}"?',
            style: const TextStyle(
              color: grey,
              fontSize: 13,
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                );
              },

              child: const Text(
                'CANCEL',
                style: TextStyle(
                  color: grey,
                  fontWeight:
                      FontWeight.w700,
                ),
              ),
            ),

            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                );

                _updateStatus(
                  newStatus,
                );
              },

              child: const Text(
                'UPDATE',
                style: TextStyle(
                  color: orange,
                  fontWeight:
                      FontWeight.w900,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // STATUS ICON
  // ============================================================

  IconData _statusIcon(
    String status,
  ) {
    switch (status) {
      case 'pending':
        return Icons
            .pending_actions_rounded;

      case 'confirmed':
        return Icons.check_rounded;

      case 'preparing':
        return Icons.restaurant_rounded;

      case 'out_for_delivery':
        return Icons
            .delivery_dining_rounded;

      case 'delivered':
        return Icons
            .check_circle_rounded;

      default:
        return Icons
            .receipt_long_rounded;
    }
  }

  // ============================================================
  // FORMAT STATUS
  // ============================================================

  String _formatStatus(
    String status,
  ) {
    switch (status) {
      case 'pending':
        return 'Pending';

      case 'confirmed':
        return 'Confirmed';

      case 'preparing':
        return 'Preparing';

      case 'out_for_delivery':
        return 'Out for Delivery';

      case 'delivered':
        return 'Delivered';

      case 'cancelled':
        return 'Cancelled';

      default:
        return status
            .replaceAll('_', ' ')
            .split(' ')
            .map(
              (word) => word.isEmpty
                  ? ''
                  : '${word[0].toUpperCase()}'
                      '${word.substring(1)}',
            )
            .join(' ');
    }
  }

  // ============================================================
  // NORMALIZE STATUS
  // ============================================================

  String _normalizeStatus(
    String? status,
  ) {
    if (status == null ||
        status.trim().isEmpty) {
      return 'pending';
    }

    final value =
        status.trim().toLowerCase();

    switch (value) {
      case 'out for delivery':
      case 'out-for-delivery':
      case 'out_for_delivery':
        return 'out_for_delivery';

      case 'pending':
        return 'pending';

      case 'confirmed':
        return 'confirmed';

      case 'preparing':
        return 'preparing';

      case 'delivered':
        return 'delivered';

      case 'cancelled':
      case 'canceled':
        return 'cancelled';

      default:
        return value;
    }
  }

  // ============================================================
  // VALUE HELPERS
  // ============================================================

  bool _hasValue(
    String? value,
  ) {
    return value != null &&
        value.trim().isNotEmpty &&
        value.trim().toLowerCase() !=
            'null';
  }

  String? _cleanNullable(
    dynamic value,
  ) {
    if (value == null) {
      return null;
    }

    final result =
        value.toString().trim();

    if (result.isEmpty ||
        result.toLowerCase() ==
            'null') {
      return null;
    }

    return result;
  }

  String? _formatToppings(
    dynamic value,
  ) {
    if (value == null) {
      return null;
    }

    if (value is List) {
      final values = value
          .map(
            (item) =>
                item.toString().trim(),
          )
          .where(
            (item) => item.isNotEmpty,
          )
          .toList();

      if (values.isEmpty) {
        return null;
      }

      return values.join(', ');
    }

    final result =
        value.toString().trim();

    if (result.isEmpty ||
        result.toLowerCase() ==
            'null' ||
        result == '[]') {
      return null;
    }

    return result;
  }

  int _toInt(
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

  double _toDouble(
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

  String _formatMoney(
    dynamic value,
  ) {
    final amount =
        _toDouble(value);

    return amount
        .toStringAsFixed(0);
  }

  // ============================================================
  // SHORT ORDER ID
  // ============================================================

  String _shortId(
    String id,
  ) {
    if (id.isEmpty) {
      return 'UNKNOWN';
    }

    if (id.length <= 8) {
      return id.toUpperCase();
    }

    return id
        .substring(0, 8)
        .toUpperCase();
  }

  // ============================================================
  // DATE
  // ============================================================

  String _formatDate(
    dynamic value,
  ) {
    if (value == null) {
      return 'Unknown date';
    }

    try {
      final date =
          DateTime.parse(
        value.toString(),
      ).toLocal();

      final day =
          date.day
              .toString()
              .padLeft(2, '0');

      final month =
          date.month
              .toString()
              .padLeft(2, '0');

      final year =
          date.year.toString();

      final hour =
          date.hour
              .toString()
              .padLeft(2, '0');

      final minute =
          date.minute
              .toString()
              .padLeft(2, '0');

      return '$day/$month/$year • '
          '$hour:$minute';
    } catch (_) {
      return value.toString();
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
              cardBlack,

          behavior:
              SnackBarBehavior.floating,

          margin:
              const EdgeInsets.all(14),

          duration:
              const Duration(
            seconds: 2,
          ),

          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              12,
            ),
          ),

          content: Row(
            children: [
              Icon(
                isError
                    ? Icons
                        .error_outline_rounded
                    : Icons
                        .check_circle_outline_rounded,

                color: isError
                    ? Colors.redAccent
                    : orange,

                size: 20,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  message,
                  style:
                      const TextStyle(
                    color: white,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
