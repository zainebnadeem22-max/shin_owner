
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/order_card.dart';
import 'owner_order_detail_screen.dart';

class OwnerOrdersScreen extends StatefulWidget {
  const OwnerOrdersScreen({super.key});

  @override
  State<OwnerOrdersScreen> createState() =>
      _OwnerOrdersScreenState();
}

class _OwnerOrdersScreenState
    extends State<OwnerOrdersScreen> {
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

  bool isLoading = true;

  String selectedFilter = 'All';

  String searchQuery = '';

  final TextEditingController searchController =
      TextEditingController();

  List<Map<String, dynamic>> orders = [];

  // ============================================================
  // FILTERS
  // ============================================================

  final List<String> filters = [
    'All',
    'Pending',
    'Confirmed',
    'Preparing',
    'Out for Delivery',
    'Delivered',
    'Cancelled',
  ];

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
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
        orders = List<Map<String, dynamic>>.from(
          response,
        );

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      _showMessage(
        'Could not load orders.',
      );
    }
  }

  // ============================================================
  // FILTERED ORDERS
  // ============================================================

  List<Map<String, dynamic>> get filteredOrders {
  Iterable<Map<String, dynamic>> result =
      orders;

  // ============================================================
  // STATUS FILTER
  // ============================================================

  if (selectedFilter != 'All') {
    final filterStatus =
        _filterToDatabaseStatus(
      selectedFilter,
    );

    result = result.where(
      (order) {
        final orderStatus =
            _normalizeDatabaseStatus(
          order['status']?.toString(),
        );

        return orderStatus ==
            filterStatus;
      },
    );
  }

  // ============================================================
  // SEARCH
  // ============================================================

  final query =
      searchQuery.trim().toLowerCase();

  if (query.isNotEmpty) {
    result = result.where(
      (order) {
        final id =
            order['id']
                    ?.toString()
                    .toLowerCase() ??
                '';

        final phone =
            order['phone']
                    ?.toString()
                    .toLowerCase() ??
                '';

        final address =
            order['delivery_address']
                    ?.toString()
                    .toLowerCase() ??
                '';

        return id.contains(query) ||
            phone.contains(query) ||
            address.contains(query);
      },
    );
  }

  return result.toList();
}

  // ============================================================
  // DATABASE STATUS
  // ============================================================

  String _filterToDatabaseStatus(
    String filter,
  ) {
    switch (filter) {
      case 'Out for Delivery':
        return 'out_for_delivery';

      default:
        return filter.toLowerCase();
    }
  }

  // ============================================================
  // CLEAR SEARCH
  // ============================================================

  void _clearSearch() {
    searchController.clear();

    setState(() {
      searchQuery = '';
    });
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

        title: const Text(
          'ORDERS',
          style: TextStyle(
            color: white,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: .7,
          ),
        ),

        actions: [
          IconButton(
            onPressed: _loadOrders,
            tooltip: 'Refresh',
            icon: const Icon(
              Icons.refresh_rounded,
              color: white,
            ),
          ),

          const SizedBox(width: 8),
        ],
      ),

      body: RefreshIndicator(
        color: orange,
        backgroundColor: cardBlack,
        onRefresh: _loadOrders,

        child: Column(
          children: [
            // ==================================================
            // SEARCH
            // ==================================================

            Padding(
              padding:
                  const EdgeInsets.fromLTRB(
                18,
                5,
                18,
                12,
              ),
              child: TextField(
                controller: searchController,

                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },

                style: const TextStyle(
                  color: white,
                  fontSize: 13,
                ),

                cursorColor: orange,

                decoration:
                    InputDecoration(
                  hintText:
                      'Search order, phone or address...',

                  hintStyle:
                      const TextStyle(
                    color: Colors.white30,
                    fontSize: 12,
                  ),

                  prefixIcon:
                      const Icon(
                    Icons.search_rounded,
                    color: orange,
                    size: 21,
                  ),

                  suffixIcon:
                      searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed:
                                  _clearSearch,
                              icon:
                                  const Icon(
                                Icons.close_rounded,
                                color: grey,
                                size: 19,
                              ),
                            )
                          : null,

                  filled: true,
                  fillColor: cardBlack,

                  contentPadding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),

                  enabledBorder:
                      OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(
                      14,
                    ),
                    borderSide:
                        const BorderSide(
                      color: border,
                    ),
                  ),

                  focusedBorder:
                      OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(
                      14,
                    ),
                    borderSide:
                        const BorderSide(
                      color: orange,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),

            // ==================================================
            // FILTERS
            // ==================================================

            SizedBox(
              height: 43,

              child: ListView.separated(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 18,
                ),

                scrollDirection:
                    Axis.horizontal,

                itemCount: filters.length,

                separatorBuilder:
                    (_, __) =>
                        const SizedBox(
                  width: 8,
                ),

                itemBuilder:
                    (context, index) {
                  final filter =
                      filters[index];

                  final selected =
                      selectedFilter ==
                          filter;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedFilter =
                            filter;
                      });
                    },

                    child: AnimatedContainer(
                      duration:
                          const Duration(
                        milliseconds: 180,
                      ),

                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 15,
                        vertical: 9,
                      ),

                      decoration:
                          BoxDecoration(
                        color: selected
                            ? orange
                            : cardBlack,

                        borderRadius:
                            BorderRadius
                                .circular(
                          20,
                        ),

                        border: Border.all(
                          color: selected
                              ? orange
                              : border,
                        ),
                      ),

                      child: Text(
                        filter,
                        style: TextStyle(
                          color: selected
                              ? black
                              : grey,
                          fontSize: 10,
                          fontWeight:
                              FontWeight.w800,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // ==================================================
            // ORDERS
            // ==================================================

            Expanded(
              child: isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(
                        color: orange,
                      ),
                    )
                  : filteredOrders.isEmpty
                      ? _emptyState()
                      : ListView.builder(
                          physics:
                              const AlwaysScrollableScrollPhysics(),

                          padding:
                              const EdgeInsets
                                  .fromLTRB(
                            18,
                            2,
                            18,
                            30,
                          ),

                          itemCount:
                              filteredOrders.length,

                          itemBuilder:
                              (context, index) {
                            final order =
                                filteredOrders[
                                    index];

                            return OrderCard(
                              order: order,

                              onTap: () {
                                _openOrderDetail(
                                  order,
                                );
                              },
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // OPEN ORDER DETAIL
  // ============================================================

Future<void> _openOrderDetail(
  Map<String, dynamic> order,
) async {
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => OwnerOrderDetailScreen(
        order: order,
      ),
    ),
  );

  if (!mounted) return;

  await _loadOrders();
}

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _emptyState() {
    final bool searching =
        searchQuery.trim().isNotEmpty;

    return ListView(
      physics:
          const AlwaysScrollableScrollPhysics(),

      children: [
        const SizedBox(height: 80),

        Icon(
          searching
              ? Icons.search_off_rounded
              : Icons.receipt_long_outlined,

          color: Colors.white24,
          size: 55,
        ),

        const SizedBox(height: 15),

        Center(
          child: Text(
            searching
                ? 'No matching orders'
                : selectedFilter == 'All'
                    ? 'No orders yet'
                    : 'No $selectedFilter orders',

            style: const TextStyle(
              color: white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),

        const SizedBox(height: 6),

        Center(
          child: Text(
            searching
                ? 'Try a different order ID, phone or address.'
                : 'Customer orders will appear here automatically.',

            textAlign: TextAlign.center,

            style: const TextStyle(
              color: grey,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
String _normalizeDatabaseStatus(
  String? status,
) {
  final value =
      status?.trim().toLowerCase() ?? '';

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
  // MESSAGE
  // ============================================================

  void _showMessage(
    String message,
  ) {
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

          content: Text(
            message,
            style:
                const TextStyle(
              color: white,
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ),
      );
  }
}

