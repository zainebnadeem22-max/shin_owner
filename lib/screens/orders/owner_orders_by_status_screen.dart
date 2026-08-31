import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'owner_order_detail_screen.dart';

class OwnerOrdersByStatusScreen extends StatefulWidget {
  final String status;
  final List<Map<String, dynamic>> orders;

  const OwnerOrdersByStatusScreen({
    super.key,
    required this.status,
    required this.orders,
  });

  @override
  State<OwnerOrdersByStatusScreen> createState() =>
      _OwnerOrdersByStatusScreenState();
}

class _OwnerOrdersByStatusScreenState
    extends State<OwnerOrdersByStatusScreen> {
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

  RealtimeChannel? _ordersChannel;

  // ============================================================
  // STATE
  // ============================================================

  late List<Map<String, dynamic>> filteredOrders;

  bool isRefreshing = false;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    filteredOrders = _filterOrders(widget.orders);

    _listenToOrders();
  }

  // ============================================================
  // FILTER ORDERS
  // ============================================================

  List<Map<String, dynamic>> _filterOrders(
    List<Map<String, dynamic>> source,
  ) {
    // "all" means show every order.
    if (widget.status == 'all') {
      final list =
          List<Map<String, dynamic>>.from(source);

      list.sort(
        (a, b) => _dateValue(
          b['created_at'],
        ).compareTo(
          _dateValue(
            a['created_at'],
          ),
        ),
      );

      return list;
    }

    final list = source.where((order) {
      return _status(order) == widget.status;
    }).toList();

    list.sort(
      (a, b) => _dateValue(
        b['created_at'],
      ).compareTo(
        _dateValue(
          a['created_at'],
        ),
      ),
    );

    return list;
  }

  // ============================================================
  // REALTIME
  // ============================================================

  void _listenToOrders() {
    _ordersChannel = _supabase
        .channel(
          'owner-status-orders-${widget.status}',
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          callback: (payload) {
            if (!mounted) return;

            _refreshOrders();
          },
        )
        .subscribe();
  }

  // ============================================================
  // REFRESH
  // ============================================================

  Future<void> _refreshOrders() async {
    if (isRefreshing) return;

    setState(() {
      isRefreshing = true;
    });

    try {
      final response = await _supabase
          .from('orders')
          .select()
          .order(
            'created_at',
            ascending: false,
          );

      if (!mounted) return;

      final allOrders =
          List<Map<String, dynamic>>.from(
        response,
      );

      setState(() {
        filteredOrders =
            _filterOrders(allOrders);

        isRefreshing = false;
      });
    } catch (e) {
      debugPrint(
        'STATUS ORDERS REFRESH ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        isRefreshing = false;
      });

      _showMessage(
        'Could not refresh orders.',
        isError: true,
      );
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    if (_ordersChannel != null) {
      _supabase.removeChannel(
        _ordersChannel!,
      );
    }

    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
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
          _pageTitle(),
          style: const TextStyle(
            color: white,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),

        actions: [
          IconButton(
            onPressed:
                isRefreshing
                    ? null
                    : _refreshOrders,

            icon: const Icon(
              Icons.refresh_rounded,
              color: orange,
            ),
          ),

          const SizedBox(width: 8),
        ],
      ),

      body: RefreshIndicator(
        color: orange,
        backgroundColor: cardBlack,

        onRefresh: _refreshOrders,

        child: filteredOrders.isEmpty
            ? ListView(
                physics:
                    const AlwaysScrollableScrollPhysics(),

                padding:
                    const EdgeInsets.all(18),

                children: [
                  const SizedBox(height: 100),

                  _emptyOrders(),
                ],
              )
            : ListView.builder(
                physics:
                    const AlwaysScrollableScrollPhysics(),

                padding:
                    const EdgeInsets.fromLTRB(
                  18,
                  10,
                  18,
                  30,
                ),

                itemCount:
                    filteredOrders.length,

                itemBuilder:
                    (context, index) {
                  final order =
                      filteredOrders[index];

                  return _orderCard(order);
                },
              ),
      ),
    );
  }

  // ============================================================
  // PAGE TITLE
  // ============================================================

  String _pageTitle() {
    if (widget.status == 'all') {
      return 'All Orders';
    }

    return '${_formatStatus(widget.status)} Orders';
  }

  // ============================================================
  // ORDER CARD
  // ============================================================

  Widget _orderCard(
    Map<String, dynamic> order,
  ) {
    final String id =
        order['id']?.toString() ??
            'Unknown';

    final String status =
        _status(order);

    final double total =
        _toDouble(
      order['total_amount'],
    );

    final String address =
        order['delivery_address']
                ?.toString()
                .trim()
                .isNotEmpty ==
            true
        ? order['delivery_address']
              .toString()
        : 'No address';

    final String phone =
        order['phone']
                ?.toString()
                .trim()
                .isNotEmpty ==
            true
        ? order['phone'].toString()
        : 'No phone';

    final String createdAt =
        _formatDate(
      order['created_at'],
    );

    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 13,
      ),

      decoration: BoxDecoration(
        color: cardBlack,

        borderRadius:
            BorderRadius.circular(18),

        border: Border.all(
          color: border,
        ),
      ),

      child: Material(
        color: Colors.transparent,

        child: InkWell(
          borderRadius:
              BorderRadius.circular(18),

          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    OwnerOrderDetailScreen(
                  order: order,
                ),
              ),
            );

            await _refreshOrders();
          },

          child: Padding(
            padding:
                const EdgeInsets.all(16),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                // ==================================================
                // HEADER
                // ==================================================

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'ORDER #${_shortId(id)}',

                        style:
                            const TextStyle(
                          color: white,
                          fontSize: 13,
                          fontWeight:
                              FontWeight.w900,
                        ),
                      ),
                    ),

                    _statusBadge(
                      status,
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // ==================================================
                // ADDRESS
                // ==================================================

                Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    const Icon(
                      Icons
                          .location_on_outlined,
                      color: orange,
                      size: 18,
                    ),

                    const SizedBox(
                      width: 8,
                    ),

                    Expanded(
                      child: Text(
                        address,

                        maxLines: 2,

                        overflow:
                            TextOverflow
                                .ellipsis,

                        style:
                            const TextStyle(
                          color: grey,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 9),

                // ==================================================
                // PHONE
                // ==================================================

                Row(
                  children: [
                    const Icon(
                      Icons
                          .phone_outlined,
                      color: orange,
                      size: 17,
                    ),

                    const SizedBox(
                      width: 8,
                    ),

                    Expanded(
                      child: Text(
                        phone,

                        style:
                            const TextStyle(
                          color: grey,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 9),

                // ==================================================
                // DATE
                // ==================================================

                Row(
                  children: [
                    const Icon(
                      Icons
                          .access_time_rounded,
                      color: orange,
                      size: 17,
                    ),

                    const SizedBox(
                      width: 8,
                    ),

                    Text(
                      createdAt,

                      style:
                          const TextStyle(
                        color: grey,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                const Divider(
                  color: border,
                  height: 1,
                ),

                const SizedBox(height: 13),

                // ==================================================
                // TOTAL + VIEW
                // ==================================================

                Row(
                  children: [
                    Column(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,

                      children: [
                        const Text(
                          'ORDER TOTAL',

                          style:
                              TextStyle(
                            color: grey,
                            fontSize: 9,
                            fontWeight:
                                FontWeight
                                    .w700,
                          ),
                        ),

                        const SizedBox(
                          height: 3,
                        ),

                        Text(
                          'Rs. ${_formatMoney(total)}',

                          style:
                              const TextStyle(
                            color: orange,
                            fontSize: 16,
                            fontWeight:
                                FontWeight
                                    .w900,
                          ),
                        ),
                      ],
                    ),

                    const Spacer(),

                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),

                      decoration:
                          BoxDecoration(
                        color: orange
                            .withOpacity(
                          .10,
                        ),

                        borderRadius:
                            BorderRadius
                                .circular(
                          10,
                        ),
                      ),

                      child: const Row(
                        children: [
                          Text(
                            'VIEW DETAILS',

                            style:
                                TextStyle(
                              color:
                                  orange,
                              fontSize: 9,
                              fontWeight:
                                  FontWeight
                                      .w900,
                              letterSpacing:
                                  .4,
                            ),
                          ),

                          SizedBox(
                            width: 5,
                          ),

                          Icon(
                            Icons
                                .arrow_forward_rounded,
                            color:
                                orange,
                            size: 15,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // STATUS BADGE
  // ============================================================

  Widget _statusBadge(
    String status,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),

      decoration: BoxDecoration(
        color:
            orange.withOpacity(.12),

        borderRadius:
            BorderRadius.circular(8),
      ),

      child: Text(
        _formatStatus(status)
            .toUpperCase(),

        style:
            const TextStyle(
          color: orange,
          fontSize: 8,
          fontWeight:
              FontWeight.w900,
          letterSpacing: .4,
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY
  // ============================================================

  Widget _emptyOrders() {
    return Container(
      width: double.infinity,

      padding:
          const EdgeInsets.symmetric(
        vertical: 45,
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

      child: Column(
        children: [
          const Icon(
            Icons
                .receipt_long_outlined,
            color: Colors.white24,
            size: 45,
          ),

          const SizedBox(height: 12),

          Text(
            'No ${_formatStatus(widget.status).toLowerCase()} orders',

            style:
                const TextStyle(
              color: white,
              fontSize: 14,
              fontWeight:
                  FontWeight.w800,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Orders with this status will appear here.',

            textAlign:
                TextAlign.center,

            style:
                TextStyle(
              color: grey,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STATUS
  // ============================================================

  String _status(
    Map<String, dynamic> order,
  ) {
    return order['status']
            ?.toString()
            .trim()
            .toLowerCase() ??
        'pending';
  }

  // ============================================================
  // DATE VALUE
  // ============================================================

  DateTime _dateValue(
    dynamic value,
  ) {
    if (value == null) {
      return DateTime.fromMillisecondsSinceEpoch(
        0,
      );
    }

    return DateTime.tryParse(
          value.toString(),
        ) ??
        DateTime.fromMillisecondsSinceEpoch(
          0,
        );
  }

  // ============================================================
  // DOUBLE
  // ============================================================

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

  // ============================================================
  // MONEY
  // ============================================================

  String _formatMoney(
    double value,
  ) {
    return value
        .toStringAsFixed(0)
        .replaceAllMapped(
          RegExp(
            r'\B(?=(\d{3})+(?!\d))',
          ),
          (match) => ',',
        );
  }

  // ============================================================
  // SHORT ID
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
  // DATE FORMAT
  // ============================================================

  String _formatDate(
    dynamic value,
  ) {
    if (value == null) {
      return 'Unknown date';
    }

    try {
      final DateTime date =
          DateTime.parse(
        value.toString(),
      ).toLocal();

      final String day =
          date.day.toString().padLeft(
                2,
                '0',
              );

      final String month =
          date.month.toString().padLeft(
                2,
                '0',
              );

      final String year =
          date.year.toString();

      final String hour =
          date.hour.toString().padLeft(
                2,
                '0',
              );

      final String minute =
          date.minute.toString().padLeft(
                2,
                '0',
              );

      return '$day/$month/$year • $hour:$minute';
    } catch (_) {
      return value.toString();
    }
  }

  // ============================================================
  // FORMAT STATUS
  // ============================================================

  String _formatStatus(
    String status,
  ) {
    switch (status.toLowerCase()) {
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

      case 'all':
        return 'All';

      default:
        return status
            .replaceAll('_', ' ')
            .split(' ')
            .map(
              (word) => word.isEmpty
                  ? ''
                  : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
            )
            .join(' ');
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
          backgroundColor: cardBlack,

          behavior:
              SnackBarBehavior.floating,

          margin:
              const EdgeInsets.all(14),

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