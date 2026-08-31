import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../login/owner_login_screen.dart';
import '../orders/owner_order_detail_screen.dart';
import '../orders/owner_orders_by_status_screen.dart';
import '../products/owner_products_screen.dart';
import '../feedback/owner_feedback_screen.dart';
import '../offers/owner_offers_screen.dart';

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState
    extends State<OwnerDashboardScreen> {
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

  final SupabaseClient _supabase = Supabase.instance.client;

  RealtimeChannel? _ordersChannel;

  // ============================================================
  // STATE
  // ============================================================

  bool isLoading = true;

  List<Map<String, dynamic>> orders = [];

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadOrders();
    _listenToOrders();
  }

  // ============================================================
  // LOAD ORDERS
  // ============================================================

  Future<void> _loadOrders() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final response = await _supabase
          .from('orders')
          .select()
          .order(
            'created_at',
            ascending: false,
          );

      if (!mounted) return;

      setState(() {
        orders = List<Map<String, dynamic>>.from(response);
        isLoading = false;
      });
    } catch (e) {
      debugPrint('OWNER DASHBOARD LOAD ERROR: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      _showMessage(
        'Could not load orders.',
        isError: true,
      );
    }
  }

  // ============================================================
  // REALTIME ORDERS
  // ============================================================

  void _listenToOrders() {
    _ordersChannel = _supabase
        .channel('owner-dashboard-orders')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          callback: (payload) {
            debugPrint(
              'REALTIME ORDER UPDATE: ${payload.eventType}',
            );

            _handleRealtimeOrderChange(payload);
          },
        )
        .subscribe();
  }

  // ============================================================
  // HANDLE REALTIME CHANGE
  // ============================================================

  void _handleRealtimeOrderChange(
    PostgresChangePayload payload,
  ) {
    if (!mounted) return;

    final String eventType =
        payload.eventType.toString().toLowerCase();

    // ----------------------------------------------------------
    // INSERT
    // ----------------------------------------------------------

    if (eventType.contains('insert')) {
      final newRecord = Map<String, dynamic>.from(
        payload.newRecord,
      );

      final String newId =
          newRecord['id']?.toString() ?? '';

      if (newId.isEmpty) {
        _loadOrders();
        return;
      }

      final bool alreadyExists = orders.any(
        (order) =>
            order['id']?.toString() == newId,
      );

      if (!alreadyExists) {
        setState(() {
          orders.insert(0, newRecord);
        });
      }

      return;
    }

    // ----------------------------------------------------------
    // UPDATE
    // ----------------------------------------------------------

    if (eventType.contains('update')) {
      final updatedRecord = Map<String, dynamic>.from(
        payload.newRecord,
      );

      final String updatedId =
          updatedRecord['id']?.toString() ?? '';

      if (updatedId.isEmpty) {
        _loadOrders();
        return;
      }

      final int index = orders.indexWhere(
        (order) =>
            order['id']?.toString() == updatedId,
      );

      if (index != -1) {
        setState(() {
          orders[index] = updatedRecord;
        });
      } else {
        _loadOrders();
      }

      return;
    }

    // ----------------------------------------------------------
    // DELETE
    // ----------------------------------------------------------

    if (eventType.contains('delete')) {
      final oldRecord = Map<String, dynamic>.from(
        payload.oldRecord,
      );

      final String deletedId =
          oldRecord['id']?.toString() ?? '';

      if (deletedId.isEmpty) {
        _loadOrders();
        return;
      }

      setState(() {
        orders.removeWhere(
          (order) =>
              order['id']?.toString() == deletedId,
        );
      });

      return;
    }

    _loadOrders();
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
  // LOGOUT
  // ============================================================

  Future<void> _logout() async {
    try {
      await _supabase.auth.signOut();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const OwnerLoginScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      debugPrint('OWNER LOGOUT ERROR: $e');

      if (!mounted) return;

      _showMessage(
        'Logout failed.',
        isError: true,
      );
    }
  }

  // ============================================================
  // ORDER COUNTS
  // ============================================================

  int get totalOrders => orders.length;

  int get pendingOrders =>
      orders.where(
        (order) => _status(order) == 'pending',
      ).length;

  int get confirmedOrders =>
      orders.where(
        (order) => _status(order) == 'confirmed',
      ).length;

  int get preparingOrders =>
      orders.where(
        (order) => _status(order) == 'preparing',
      ).length;

  int get deliveryOrders =>
      orders.where(
        (order) =>
            _status(order) == 'out_for_delivery',
      ).length;

  int get deliveredOrders =>
      orders.where(
        (order) => _status(order) == 'delivered',
      ).length;

  // ============================================================
  // TOTAL SALES
  // ALL-TIME DELIVERED SALES
  // ============================================================

  double get totalSales {
    double total = 0;

    for (final order in orders) {
      final String status = _status(order);

      if (status != 'delivered') {
        continue;
      }

      total += _toDouble(
        order['total_amount'],
      );
    }

    return total;
  }

  // ============================================================
  // TODAY'S SALES
  // ============================================================

  double get todaySales {
    final DateTime now = DateTime.now();

    double total = 0;

    for (final order in orders) {
      final String status = _status(order);

      if (status != 'delivered') {
        continue;
      }

      final DateTime? createdAt =
          _parseDate(order['created_at']);

      if (createdAt == null) {
        continue;
      }

      final DateTime localDate =
          createdAt.toLocal();

      final bool isToday =
          localDate.year == now.year &&
          localDate.month == now.month &&
          localDate.day == now.day;

      if (isToday) {
        total += _toDouble(
          order['total_amount'],
        );
      }
    }

    return total;
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: black,

      // ========================================================
      // APP BAR
      // ========================================================

      appBar: AppBar(
        backgroundColor: black,
        elevation: 0,
        titleSpacing: 18,

        title: Row(
          children: [
            Image.asset(
              'assets/images/shin_logo.png',
              width: 55,
              height: 42,
              fit: BoxFit.contain,
            ),

            const SizedBox(width: 10),

            const Text(
              'OWNER PANEL',
              style: TextStyle(
                color: white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: .7,
              ),
            ),
          ],
        ),

        actions: [
          IconButton(
            onPressed: isLoading
                ? null
                : _loadOrders,
            tooltip: 'Refresh',
            icon: const Icon(
              Icons.refresh_rounded,
              color: white,
            ),
          ),

          IconButton(
            onPressed: _showLogoutDialog,
            tooltip: 'Logout',
            icon: const Icon(
              Icons.logout_rounded,
              color: orange,
            ),
          ),

          const SizedBox(width: 8),
        ],
      ),

      // ========================================================
      // BODY
      // ========================================================

      body: RefreshIndicator(
        color: orange,
        backgroundColor: cardBlack,
        onRefresh: _loadOrders,

        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: orange,
                ),
              )
            : SingleChildScrollView(
                physics:
                    const AlwaysScrollableScrollPhysics(),

                padding: const EdgeInsets.fromLTRB(
                  18,
                  10,
                  18,
                  35,
                ),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    // ==================================================
                    // WELCOME
                    // ==================================================

                    const Text(
                      'Welcome back 👋',
                      style: TextStyle(
                        color: grey,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      'SHIN Dashboard',
                      style: TextStyle(
                        color: white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ==================================================
                    // SALES OVERVIEW
                    // ==================================================

                    const Text(
                      'SALES OVERVIEW',
                      style: TextStyle(
                        color: white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: _salesCard(
                            title: 'TOTAL SALES',
                            subtitle:
                                'All delivered orders',
                            amount: totalSales,
                            icon:
                                Icons.payments_rounded,
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: _salesCard(
                            title: "TODAY'S SALES",
                            subtitle:
                                'Delivered today',
                            amount: todaySales,
                            icon: Icons.today_rounded,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // ==================================================
                    // MANAGEMENT
                    // ==================================================

                    const Text(
                      'MANAGEMENT',
                      style: TextStyle(
                        color: white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),

                    const SizedBox(height: 12),

                    _inventoryButton(),

                    const SizedBox(height: 12),

                   _feedbackButton(),

const SizedBox(height: 12),

_offersButton(),

const SizedBox(height: 28),
                    // ==================================================
                    // ORDER OVERVIEW
                    // ==================================================

                    const Text(
                      'ORDER OVERVIEW',
                      style: TextStyle(
                        color: white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),

                    const SizedBox(height: 12),

                    GridView.count(
                      crossAxisCount:
                          MediaQuery.of(context)
                                      .size
                                      .width >
                                  700
                              ? 4
                              : 2,

                      shrinkWrap: true,

                      physics:
                          const NeverScrollableScrollPhysics(),

                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,

                      childAspectRatio: 1.35,

                      children: [
                        _statCard(
                          title: 'Total Orders',
                          value:
                              totalOrders.toString(),
                          icon:
                              Icons.receipt_long_rounded,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    OwnerOrdersByStatusScreen(
                                  status: 'all',
                                  orders: orders,
                                ),
                              ),
                            );
                          },
                        ),

                        _statCard(
                          title: 'Pending',
                          value:
                              pendingOrders.toString(),
                          icon:
                              Icons.pending_actions_rounded,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    OwnerOrdersByStatusScreen(
                                  status: 'pending',
                                  orders: orders,
                                ),
                              ),
                            );
                          },
                        ),

                        _statCard(
                          title: 'Preparing',
                          value:
                              preparingOrders.toString(),
                          icon:
                              Icons.restaurant_rounded,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    OwnerOrdersByStatusScreen(
                                  status: 'preparing',
                                  orders: orders,
                                ),
                              ),
                            );
                          },
                        ),

                        _statCard(
                          title: 'Delivered',
                          value:
                              deliveredOrders.toString(),
                          icon:
                              Icons.check_circle_outline_rounded,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    OwnerOrdersByStatusScreen(
                                  status: 'delivered',
                                  orders: orders,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // ==================================================
                    // ORDER STATUS
                    // ==================================================

                    const Text(
                      'ORDER STATUS',
                      style: TextStyle(
                        color: white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),

                    const SizedBox(height: 12),

                    _statusRow(
                      'Pending',
                      pendingOrders,
                      Icons.pending_actions_rounded,
                    ),

                    _statusRow(
                      'Confirmed',
                      confirmedOrders,
                      Icons.check_rounded,
                    ),

                    _statusRow(
                      'Preparing',
                      preparingOrders,
                      Icons.restaurant_rounded,
                    ),

                    _statusRow(
                      'Out for Delivery',
                      deliveryOrders,
                      Icons.delivery_dining_rounded,
                    ),

                    _statusRow(
                      'Delivered',
                      deliveredOrders,
                      Icons.check_circle_rounded,
                    ),

                    const SizedBox(height: 28),

                    // ==================================================
                    // RECENT ORDERS
                    // ==================================================

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,

                      children: [
                        const Text(
                          'RECENT ORDERS',
                          style: TextStyle(
                            color: white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: .8,
                          ),
                        ),

                        TextButton.icon(
                          onPressed: isLoading
                              ? null
                              : _loadOrders,

                          icon: const Icon(
                            Icons.refresh_rounded,
                            color: orange,
                            size: 17,
                          ),

                          label: const Text(
                            'Refresh',
                            style: TextStyle(
                              color: orange,
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 5),

                    // ==================================================
                    // EMPTY / ORDERS
                    // ==================================================

                    if (orders.isEmpty)
                      _emptyOrders()
                    else
                      ...orders
                          .take(10)
                          .map(
                            (order) =>
                                _orderCard(order),
                          ),
                  ],
                ),
              ),
      ),
    );
  }

  // ============================================================
  // INVENTORY BUTTON
  // ============================================================

  Widget _inventoryButton() {
    return Material(
      color: Colors.transparent,

      child: InkWell(
        borderRadius: BorderRadius.circular(17),

        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  const OwnerProductsScreen(),
            ),
          );
        },

        child: Container(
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

          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,

                decoration: BoxDecoration(
                  color:
                      orange.withOpacity(.12),

                  borderRadius:
                      BorderRadius.circular(13),
                ),

                child: const Icon(
                  Icons.inventory_2_rounded,
                  color: orange,
                  size: 23,
                ),
              ),

              const SizedBox(width: 14),

              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      'Inventory Management',
                      style: TextStyle(
                        color: white,
                        fontSize: 14,
                        fontWeight:
                            FontWeight.w900,
                      ),
                    ),

                    SizedBox(height: 4),

                    Text(
                      'Manage products, stock and availability',
                      style: TextStyle(
                        color: grey,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: orange,
                size: 17,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // FEEDBACK BUTTON
  // ============================================================

  Widget _feedbackButton() {
    return Material(
      color: Colors.transparent,

      child: InkWell(
        borderRadius: BorderRadius.circular(17),

        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  const OwnerFeedbackScreen(),
            ),
          );
        },

        child: Container(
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

          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,

                decoration: BoxDecoration(
                  color:
                      orange.withOpacity(.12),

                  borderRadius:
                      BorderRadius.circular(13),
                ),

                child: const Icon(
                  Icons.rate_review_outlined,
                  color: orange,
                  size: 23,
                ),
              ),

              const SizedBox(width: 14),

              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      'Customer Feedback',
                      style: TextStyle(
                        color: white,
                        fontSize: 14,
                        fontWeight:
                            FontWeight.w900,
                      ),
                    ),

                    SizedBox(height: 4),

                    Text(
                      'View customer ratings and feedback',
                      style: TextStyle(
                        color: grey,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: orange,
                size: 17,
              ),
            ],
          ),
        ),
      ),
    );
  }

// ============================================================
// OFFERS BUTTON
// ============================================================

Widget _offersButton() {
  return Material(
    color: Colors.transparent,

    child: InkWell(
      borderRadius: BorderRadius.circular(17),

      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const OwnerOffersScreen(),
          ),
        );
      },

      child: Container(
        width: double.infinity,

        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: cardBlack,

          borderRadius: BorderRadius.circular(17),

          border: Border.all(
            color: border,
          ),
        ),

        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,

              decoration: BoxDecoration(
                color: orange.withOpacity(.12),

                borderRadius: BorderRadius.circular(13),
              ),

              child: const Icon(
                Icons.local_offer_outlined,
                color: orange,
                size: 23,
              ),
            ),

            const SizedBox(width: 14),

            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    'Offers & Discounts',
                    style: TextStyle(
                      color: white,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),

                  SizedBox(height: 4),

                  Text(
                    'Create and manage offers and discounts',
                    style: TextStyle(
                      color: grey,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: orange,
              size: 17,
            ),
          ],
        ),
      ),
    ),
  );
}
  // ============================================================
  // SALES CARD
  // ============================================================

  Widget _salesCard({
    required String title,
    required String subtitle,
    required double amount,
    required IconData icon,
  }) {
    return Container(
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
            children: [
              Container(
                width: 36,
                height: 36,

                decoration: BoxDecoration(
                  color:
                      orange.withOpacity(.12),

                  borderRadius:
                      BorderRadius.circular(10),
                ),

                child: Icon(
                  icon,
                  color: orange,
                  size: 19,
                ),
              ),

              const Spacer(),

              const Icon(
                Icons.trending_up_rounded,
                color: orange,
                size: 18,
              ),
            ],
          ),

          const SizedBox(height: 15),

          Text(
            'Rs. ${_formatMoney(amount)}',

            maxLines: 1,

            overflow:
                TextOverflow.ellipsis,

            style: const TextStyle(
              color: white,
              fontSize: 20,
              fontWeight:
                  FontWeight.w900,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            title,

            style: const TextStyle(
              color: grey,
              fontSize: 9,
              fontWeight:
                  FontWeight.w800,
              letterSpacing: .5,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            subtitle,

            maxLines: 1,

            overflow:
                TextOverflow.ellipsis,

            style: const TextStyle(
              color: Colors.white38,
              fontSize: 8,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STAT CARD
  // ============================================================

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,

      child: InkWell(
        borderRadius:
            BorderRadius.circular(17),

        onTap: onTap,

        child: Container(
          padding:
              const EdgeInsets.all(15),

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

            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,

            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    color: orange,
                    size: 22,
                  ),

                  const Spacer(),

                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Colors.white38,
                    size: 13,
                  ),
                ],
              ),

              Text(
                value,

                style:
                    const TextStyle(
                  color: white,
                  fontSize: 25,
                  fontWeight:
                      FontWeight.w900,
                ),
              ),

              Text(
                title,

                maxLines: 1,

                overflow:
                    TextOverflow.ellipsis,

                style:
                    const TextStyle(
                  color: grey,
                  fontSize: 11,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // STATUS ROW
  // ============================================================

  Widget _statusRow(
    String title,
    int count,
    IconData icon,
  ) {
    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 9,
      ),

      padding:
          const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 13,
      ),

      decoration: BoxDecoration(
        color: cardBlack,

        borderRadius:
            BorderRadius.circular(14),

        border: Border.all(
          color: border,
        ),
      ),

      child: Row(
        children: [
          Icon(
            icon,
            color: orange,
            size: 19,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              title,

              style:
                  const TextStyle(
                color: white,
                fontSize: 12,
                fontWeight:
                    FontWeight.w700,
              ),
            ),
          ),

          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),

            decoration:
                BoxDecoration(
              color:
                  orange.withOpacity(.10),

              borderRadius:
                  BorderRadius.circular(8),
            ),

            child: Text(
              count.toString(),

              style:
                  const TextStyle(
                color: orange,
                fontSize: 13,
                fontWeight:
                    FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ORDER CARD
  // ============================================================

  Widget _orderCard(
    Map<String, dynamic> order,
  ) {
    final String id =
        order['id']?.toString() ?? 'Unknown';

    final String status = _status(order);

    final double total =
        _toDouble(
      order['total_amount'],
    );

    final String address =
        order['delivery_address']?.toString() ??
            'No address';

    final String phone =
        order['phone']?.toString() ??
            'No phone';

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

            if (mounted) {
              await _loadOrders();
            }
          },

          child: Padding(
            padding:
                const EdgeInsets.all(16),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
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

                    _statusBadge(status),
                  ],
                ),

                const SizedBox(height: 14),

                Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: orange,
                      size: 18,
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        address,

                        maxLines: 2,

                        overflow:
                            TextOverflow.ellipsis,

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

                Row(
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      color: orange,
                      size: 17,
                    ),

                    const SizedBox(width: 8),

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

                Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      color: orange,
                      size: 17,
                    ),

                    const SizedBox(width: 8),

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

                Row(
                  children: [
                    Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [
                        const Text(
                          'ORDER TOTAL',

                          style:
                              TextStyle(
                            color: grey,
                            fontSize: 9,
                            fontWeight:
                                FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 3),

                        Text(
                          'Rs. ${_formatMoney(total)}',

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

                    const Spacer(),

                    Container(
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),

                      decoration:
                          BoxDecoration(
                        color: orange.withOpacity(.10),

                        borderRadius:
                            BorderRadius.circular(10),
                      ),

                      child: const Row(
                        children: [
                          Text(
                            'VIEW DETAILS',

                            style:
                                TextStyle(
                              color: orange,
                              fontSize: 9,
                              fontWeight:
                                  FontWeight.w900,
                              letterSpacing: .4,
                            ),
                          ),

                          SizedBox(width: 5),

                          Icon(
                            Icons.arrow_forward_rounded,
                            color: orange,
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
    final String formatted =
        _formatStatus(status).toUpperCase();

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
        formatted,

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
  // EMPTY ORDERS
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
            Icons.receipt_long_outlined,
            color: Colors.white24,
            size: 45,
          ),

          const SizedBox(height: 12),

          const Text(
            'No orders yet',

            style:
                TextStyle(
              color: white,
              fontSize: 14,
              fontWeight:
                  FontWeight.w800,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Customer orders will appear here.',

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
  // LOGOUT DIALOG
  // ============================================================

  void _showLogoutDialog() {
    showDialog(
      context: context,

      builder: (_) {
        return AlertDialog(
          backgroundColor: cardBlack,

          title: const Text(
            'Logout?',

            style: TextStyle(
              color: white,
              fontWeight:
                  FontWeight.w900,
            ),
          ),

          content: const Text(
            'Are you sure you want to logout from the owner panel?',

            style: TextStyle(
              color: grey,
              fontSize: 13,
            ),
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context),

              child: const Text(
                'CANCEL',

                style:
                    TextStyle(
                  color: grey,
                  fontWeight:
                      FontWeight.w700,
                ),
              ),
            ),

            TextButton(
              onPressed: () {
                Navigator.pop(context);

                _logout();
              },

              child: const Text(
                'LOGOUT',

                style:
                    TextStyle(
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
  // MESSAGE
  // ============================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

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
                BorderRadius.circular(12),
          ),

          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,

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
  // DATE PARSER
  // ============================================================

  DateTime? _parseDate(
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

  // ============================================================
  // FORMAT MONEY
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
  // FORMAT DATE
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
          date.day.toString().padLeft(2, '0');

      final String month =
          date.month.toString().padLeft(2, '0');

      final String year =
          date.year.toString();

      final String hour =
          date.hour.toString().padLeft(2, '0');

      final String minute =
          date.minute.toString().padLeft(2, '0');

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
}