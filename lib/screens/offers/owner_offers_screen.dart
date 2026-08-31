import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OwnerOffersScreen extends StatefulWidget {
  const OwnerOffersScreen({super.key});

  @override
  State<OwnerOffersScreen> createState() => _OwnerOffersScreenState();
}

class _OwnerOffersScreenState extends State<OwnerOffersScreen> {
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

  // ============================================================
  // STATE
  // ============================================================

  bool _isLoading = true;

  List<Map<String, dynamic>> _offers = [];
  List<Map<String, dynamic>> _products = [];

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // ============================================================
  // LOAD OFFERS + PRODUCTS
  // ============================================================

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final results = await Future.wait([
        _supabase
            .from('offers')
            .select()
            .order('created_at', ascending: false),
        _supabase
            .from('products')
            .select(
              'id,name,price,image_url,is_available,stock_quantity',
            )
            .order('name', ascending: true),
      ]);

      if (!mounted) return;

      setState(() {
        _offers = List<Map<String, dynamic>>.from(results[0]);
        _products = List<Map<String, dynamic>>.from(results[1]);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('OWNER OFFERS LOAD ERROR: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Could not load offers.',
        isError: true,
      );
    }
  }

  // ============================================================
  // TOGGLE OFFER
  // ============================================================

  Future<void> _toggleOffer(
    Map<String, dynamic> offer,
  ) async {
    final String id = offer['id']?.toString() ?? '';

    if (id.isEmpty) return;

    final bool currentValue = offer['is_active'] == true;

    try {
      await _supabase
          .from('offers')
          .update({
            'is_active': !currentValue,
            'updated_at': DateTime.now()
                .toUtc()
                .toIso8601String(),
          })
          .eq('id', id);

      await _loadData();

      if (!mounted) return;

      _showMessage(
        currentValue
            ? 'Offer deactivated.'
            : 'Offer activated.',
      );
    } catch (e) {
      debugPrint('OWNER OFFER TOGGLE ERROR: $e');

      if (!mounted) return;

      _showMessage(
        'Could not update offer.',
        isError: true,
      );
    }
  }

  // ============================================================
  // DELETE OFFER
  // ============================================================

  Future<void> _deleteOffer(
    Map<String, dynamic> offer,
  ) async {
    final String id = offer['id']?.toString() ?? '';

    if (id.isEmpty) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (_) {
        return AlertDialog(
          backgroundColor: cardBlack,
          title: const Text(
            'Delete Offer?',
            style: TextStyle(
              color: white,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: const Text(
            'This offer will be permanently deleted.',
            style: TextStyle(
              color: grey,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text(
                'CANCEL',
                style: TextStyle(
                  color: grey,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text(
                'DELETE',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _supabase
          .from('offers')
          .delete()
          .eq('id', id);

      await _loadData();

      if (!mounted) return;

      _showMessage('Offer deleted.');
    } catch (e) {
      debugPrint('OWNER OFFER DELETE ERROR: $e');

      if (!mounted) return;

      _showMessage(
        'Could not delete offer.',
        isError: true,
      );
    }
  }

  // ============================================================
  // CREATE OFFER
  // ============================================================

  Future<void> _createOffer({
    required String title,
    required String description,
    required String offerType,
    required String discountType,
    required String discountValue,
    required String minimumOrder,
    required String maximumDiscount,
    required String buyQuantity,
    required String freeQuantity,
    required String? productId,
    required String? freeProductId,
    required DateTime? startDate,
    required DateTime? endDate,
  }) async {
    final String cleanTitle = title.trim();
    final String cleanDescription = description.trim();

    // ----------------------------------------------------------
    // TITLE
    // ----------------------------------------------------------

    if (cleanTitle.isEmpty) {
      _showMessage(
        'Offer title is required.',
        isError: true,
      );
      return;
    }

    // ----------------------------------------------------------
    // DATES
    // ----------------------------------------------------------

    if (startDate == null || endDate == null) {
      _showMessage(
        'Please select start and end dates.',
        isError: true,
      );
      return;
    }

    if (endDate.isBefore(startDate) ||
        endDate.isAtSameMomentAs(startDate)) {
      _showMessage(
        'End date must be after start date.',
        isError: true,
      );
      return;
    }

    // ----------------------------------------------------------
    // MINIMUM ORDER
    // ----------------------------------------------------------

    final double minimum = double.tryParse(
          minimumOrder.trim().isEmpty
              ? '0'
              : minimumOrder.trim(),
        ) ??
        -1;

    if (minimum < 0) {
      _showMessage(
        'Enter a valid minimum order.',
        isError: true,
      );
      return;
    }

    // ----------------------------------------------------------
    // PRODUCT ID
    // ----------------------------------------------------------

    int? parsedProductId;

    if (productId != null && productId.trim().isNotEmpty) {
      parsedProductId = int.tryParse(productId.trim());

      if (parsedProductId == null) {
        _showMessage(
          'Invalid product selected.',
          isError: true,
        );
        return;
      }
    }

    // ----------------------------------------------------------
    // FREE PRODUCT ID
    // ----------------------------------------------------------

    int? parsedFreeProductId;

    if (freeProductId != null &&
        freeProductId.trim().isNotEmpty) {
      parsedFreeProductId =
          int.tryParse(freeProductId.trim());

      if (parsedFreeProductId == null) {
        _showMessage(
          'Invalid free product selected.',
          isError: true,
        );
        return;
      }
    }

    // ----------------------------------------------------------
    // BUY X GET Y
    // ----------------------------------------------------------

    if (offerType == 'buy_x_get_y') {
      final int? buy = int.tryParse(
        buyQuantity.trim(),
      );

      final int? free = int.tryParse(
        freeQuantity.trim(),
      );

      if (buy == null || buy <= 0) {
        _showMessage(
          'Enter a valid buy quantity.',
          isError: true,
        );
        return;
      }

      if (free == null || free <= 0) {
        _showMessage(
          'Enter a valid free quantity.',
          isError: true,
        );
        return;
      }

      if (parsedProductId == null) {
        _showMessage(
          'Please select the product to buy.',
          isError: true,
        );
        return;
      }

      if (parsedFreeProductId == null) {
        _showMessage(
          'Please select the free product.',
          isError: true,
        );
        return;
      }
    }

    // ----------------------------------------------------------
    // DISCOUNT OFFERS
    // ----------------------------------------------------------

    if (offerType == 'discount') {
      final double? discount = double.tryParse(
        discountValue.trim(),
      );

      if (discount == null || discount <= 0) {
        _showMessage(
          'Enter a valid discount value.',
          isError: true,
        );
        return;
      }

      if (discountType == 'percentage' &&
          discount > 100) {
        _showMessage(
          'Percentage discount cannot exceed 100%.',
          isError: true,
        );
        return;
      }

      final double maximum = double.tryParse(
            maximumDiscount.trim().isEmpty
                ? '0'
                : maximumDiscount.trim(),
          ) ??
          -1;

      if (maximum < 0) {
        _showMessage(
          'Enter a valid maximum discount.',
          isError: true,
        );
        return;
      }
    }

    // ----------------------------------------------------------
    // INSERT
    // ----------------------------------------------------------

    try {
      final Map<String, dynamic> data = {
        'title': cleanTitle,

        'description': cleanDescription.isEmpty
            ? null
            : cleanDescription,

        // IMPORTANT:
        // Database constraint allows:
        // percentage
        // fixed
        // bogo
        // buy_x_get_y
        // free_product
        'offer_type': offerType == 'discount'
    ? discountType
    : offerType,

        'discount_type': offerType == 'discount'
            ? discountType
            : 'fixed',

        'discount_value': offerType == 'discount'
            ? double.parse(
                discountValue.trim(),
              )
            : 0,

        // product_id is BIGINT in Supabase
        'product_id': parsedProductId,

        // free_product_id is BIGINT in Supabase
        'free_product_id':
            offerType == 'buy_x_get_y'
                ? parsedFreeProductId
                : null,

        'buy_quantity':
            offerType == 'buy_x_get_y'
                ? int.parse(
                    buyQuantity.trim(),
                  )
                : null,

        'free_quantity':
            offerType == 'buy_x_get_y'
                ? int.parse(
                    freeQuantity.trim(),
                  )
                : null,

        'minimum_order': minimum,

        'maximum_discount':
            offerType == 'discount'
                ? double.parse(
                    maximumDiscount.trim().isEmpty
                        ? '0'
                        : maximumDiscount.trim(),
                  )
                : 0,

        'start_date': startDate
            .toUtc()
            .toIso8601String(),

        'end_date': endDate
            .toUtc()
            .toIso8601String(),

        'is_active': true,

        'updated_at': DateTime.now()
            .toUtc()
            .toIso8601String(),
      };

      debugPrint('OWNER OFFER DATA: $data');

      await _supabase
          .from('offers')
          .insert(data);

      if (!mounted) return;

      Navigator.pop(context);

      await _loadData();

      if (!mounted) return;

      _showMessage(
        'Offer created successfully.',
      );
    } catch (e) {
      debugPrint(
        'OWNER OFFER CREATE ERROR: $e',
      );

      if (!mounted) return;

      _showMessage(
        'Could not create offer.',
        isError: true,
      );
    }
  }

  // ============================================================
  // SHOW CREATE FORM
  // ============================================================

  void _showOfferForm() {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final discountController = TextEditingController();
    final minimumOrderController = TextEditingController();
    final maximumDiscountController = TextEditingController();
    final buyQuantityController = TextEditingController();
    final freeQuantityController = TextEditingController();

    String offerType = 'discount';
    String discountType = 'percentage';

    String? productId;
    String? freeProductId;

    DateTime? startDate;
    DateTime? endDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardBlack,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (
            context,
            setModalState,
          ) {
            final bool isBuyGet =
                offerType == 'buy_x_get_y';

            return Padding(
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 20,
                bottom: MediaQuery.of(context)
                        .viewInsets
                        .bottom +
                    20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    // ==================================================
                    // HEADER
                    // ==================================================

                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Create Offer',
                            style: TextStyle(
                              color: white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            color: grey,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // ==================================================
                    // TITLE
                    // ==================================================

                    _field(
                      controller: titleController,
                      label: 'Offer Title',
                      hint: 'e.g. Weekend Special',
                    ),

                    const SizedBox(height: 12),

                    // ==================================================
                    // DESCRIPTION
                    // ==================================================

                    _field(
                      controller: descriptionController,
                      label: 'Description',
                      hint: 'Optional',
                      maxLines: 3,
                    ),

                    const SizedBox(height: 16),

                    // ==================================================
                    // OFFER TYPE
                    // ==================================================

                    const Text(
                      'Offer Type',
                      style: TextStyle(
                        color: grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 7),

                    DropdownButtonFormField<String>(
                      value: offerType,
                      dropdownColor: cardBlack,
                      style: const TextStyle(
                        color: white,
                        fontSize: 13,
                      ),
                      decoration: _inputDecoration(''),
                      items: const [
                        DropdownMenuItem(
                          value: 'discount',
                          child: Text(
                            'Discount Offer',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'buy_x_get_y',
                          child: Text(
                            'Buy X Get Y Free',
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;

                        setModalState(() {
                          offerType = value;

                          if (offerType ==
                              'buy_x_get_y') {
                            discountController.clear();
                            maximumDiscountController
                                .clear();
                          }
                        });
                      },
                    ),

                    const SizedBox(height: 16),

                    // ==================================================
                    // DISCOUNT SECTION
                    // ==================================================

                    if (!isBuyGet) ...[
                      const Text(
                        'Discount Type',
                        style: TextStyle(
                          color: grey,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 7),

                      DropdownButtonFormField<String>(
                        value: discountType,
                        dropdownColor: cardBlack,
                        style: const TextStyle(
                          color: white,
                          fontSize: 13,
                        ),
                        decoration:
                            _inputDecoration(''),
                        items: const [
                          DropdownMenuItem(
                            value: 'percentage',
                            child: Text(
                              'Percentage (%)',
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'fixed',
                            child: Text(
                              'Fixed Amount (Rs.)',
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;

                          setModalState(() {
                            discountType = value;
                          });
                        },
                      ),

                      const SizedBox(height: 12),

                      _field(
                        controller:
                            discountController,
                        label: 'Discount Value',
                        hint: discountType ==
                                'percentage'
                            ? 'e.g. 20'
                            : 'e.g. 500',
                        keyboardType:
                            const TextInputType
                                .numberWithOptions(
                          decimal: true,
                        ),
                      ),

                      const SizedBox(height: 12),

                      _field(
                        controller:
                            maximumDiscountController,
                        label: 'Maximum Discount',
                        hint: '0 = no limit',
                        keyboardType:
                            const TextInputType
                                .numberWithOptions(
                          decimal: true,
                        ),
                      ),

                      const SizedBox(height: 12),

                      _productDropdown(
                        label: 'Apply To Product',
                        value: productId,
                        allowAll: true,
                        onChanged: (value) {
                          setModalState(() {
                            productId = value;
                          });
                        },
                      ),
                    ],

                    // ==================================================
                    // BUY X GET Y SECTION
                    // ==================================================

                    if (isBuyGet) ...[
                      _field(
                        controller:
                            buyQuantityController,
                        label: 'Buy Quantity',
                        hint: 'e.g. 1',
                        keyboardType:
                            TextInputType.number,
                      ),

                      const SizedBox(height: 12),

                      _productDropdown(
                        label: 'Product To Buy',
                        value: productId,
                        allowAll: false,
                        onChanged: (value) {
                          setModalState(() {
                            productId = value;
                          });
                        },
                      ),

                      const SizedBox(height: 12),

                      _field(
                        controller:
                            freeQuantityController,
                        label: 'Free Quantity',
                        hint: 'e.g. 1',
                        keyboardType:
                            TextInputType.number,
                      ),

                      const SizedBox(height: 12),

                      _productDropdown(
                        label: 'Free Product',
                        value: freeProductId,
                        allowAll: false,
                        onChanged: (value) {
                          setModalState(() {
                            freeProductId = value;
                          });
                        },
                      ),
                    ],

                    const SizedBox(height: 12),

                    // ==================================================
                    // MINIMUM ORDER
                    // ==================================================

                    _field(
                      controller:
                          minimumOrderController,
                      label: 'Minimum Order',
                      hint: '0 = no minimum',
                      keyboardType:
                          const TextInputType
                              .numberWithOptions(
                        decimal: true,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ==================================================
                    // START DATE
                    // ==================================================

                    _dateButton(
                      title: 'Start Date',
                      date: startDate,
                      onTap: () async {
                        final DateTime today =
                            DateTime.now();

                        final DateTime? selected =
                            await showDatePicker(
                          context: context,
                          firstDate: DateTime(
                            today.year,
                            today.month,
                            today.day,
                          ),
                          lastDate: DateTime.now()
                              .add(
                            const Duration(
                              days: 3650,
                            ),
                          ),
                          initialDate:
                              startDate ?? today,
                        );

                        if (selected != null) {
                          setModalState(() {
                            startDate = selected;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 10),

                    // ==================================================
                    // END DATE
                    // ==================================================

                    _dateButton(
                      title: 'End Date',
                      date: endDate,
                      onTap: () async {
                        final DateTime today =
                            DateTime.now();

                        final DateTime first =
                            startDate ??
                                DateTime(
                                  today.year,
                                  today.month,
                                  today.day,
                                );

                        final DateTime? selected =
                            await showDatePicker(
                          context: context,
                          firstDate: first,
                          lastDate: DateTime.now()
                              .add(
                            const Duration(
                              days: 3650,
                            ),
                          ),
                          initialDate:
                              endDate ?? first,
                        );

                        if (selected != null) {
                          setModalState(() {
                            endDate = selected;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 22),

                    // ==================================================
                    // CREATE BUTTON
                    // ==================================================

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: orange,
                          foregroundColor: white,
                          shape:
                              RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(
                              14,
                            ),
                          ),
                        ),
                        onPressed: () async {
                          await _createOffer(
                            title:
                                titleController.text,
                            description:
                                descriptionController
                                    .text,
                            offerType: offerType,
                            discountType:
                                discountType,
                            discountValue:
                                discountController
                                    .text,
                            minimumOrder:
                                minimumOrderController
                                    .text,
                            maximumDiscount:
                                maximumDiscountController
                                    .text,
                            buyQuantity:
                                buyQuantityController
                                    .text,
                            freeQuantity:
                                freeQuantityController
                                    .text,
                            productId: productId,
                            freeProductId:
                                freeProductId,
                            startDate: startDate,
                            endDate: endDate,
                          );
                        },
                        child: const Text(
                          'CREATE OFFER',
                          style: TextStyle(
                            fontWeight:
                                FontWeight.w900,
                            letterSpacing: .5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ============================================================
  // PRODUCT DROPDOWN
  // ============================================================

  Widget _productDropdown({
    required String label,
    required String? value,
    required bool allowAll,
    required ValueChanged<String?> onChanged,
  }) {
    final List<DropdownMenuItem<String>> items = [];

    if (allowAll) {
      items.add(
        const DropdownMenuItem<String>(
          value: null,
          child: Text(
            'All Products',
          ),
        ),
      );
    }

    for (final product in _products) {
      final String id =
          product['id']?.toString() ?? '';

      final String name =
          product['name']?.toString() ??
              'Unnamed Product';

      if (id.isEmpty) continue;

      items.add(
        DropdownMenuItem<String>(
          value: id,
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    String? safeValue = value;

    final bool exists = items.any(
      (item) => item.value == safeValue,
    );

    if (!exists) {
      safeValue = null;
    }

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: grey,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 7),

        DropdownButtonFormField<String>(
          value: safeValue,
          isExpanded: true,
          dropdownColor: cardBlack,
          style: const TextStyle(
            color: white,
            fontSize: 13,
          ),
          decoration: _inputDecoration(
            allowAll
                ? 'All Products'
                : 'Select product',
          ),
          items: items,
          onChanged: onChanged,
        ),
      ],
    );
  }

  // ============================================================
  // OFFER CARD
  // ============================================================

  Widget _offerCard(
    Map<String, dynamic> offer,
  ) {
    final String title =
        offer['title']?.toString() ??
            'Untitled Offer';

    final String description =
        offer['description']?.toString() ??
            '';

    final bool isActive =
        offer['is_active'] == true;

    final String startDate =
        _formatDate(offer['start_date']);

    final String endDate =
        _formatDate(offer['end_date']);

    final double minimumOrder =
        _toDouble(
      offer['minimum_order'],
    );

    final String offerType =
        offer['offer_type']?.toString() ??
            'discount';

    return Container(
      margin: const EdgeInsets.only(
        bottom: 14,
      ),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBlack,
        borderRadius:
            BorderRadius.circular(18),
        border: Border.all(
          color: border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          // ------------------------------------------------------
          // TITLE + STATUS
          // ------------------------------------------------------

          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),

              const SizedBox(width: 10),

              _activeBadge(isActive),
            ],
          ),

          const SizedBox(height: 10),

          // ------------------------------------------------------
          // OFFER VALUE
          // ------------------------------------------------------

          Text(
            _offerValueText(offer),
            style: const TextStyle(
              color: orange,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            _offerTypeText(offer),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),

          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),

            Text(
              description,
              style: const TextStyle(
                color: grey,
                fontSize: 12,
              ),
            ),
          ],

          const SizedBox(height: 14),

          // ------------------------------------------------------
          // PRODUCT INFO
          // ------------------------------------------------------

          if (offerType == 'buy_x_get_y') ...[
            _infoRow(
              Icons.shopping_bag_outlined,
              'Buy ${offer['buy_quantity'] ?? 0} × ${_productName(offer['product_id'])}',
            ),

            const SizedBox(height: 8),

            _infoRow(
              Icons.card_giftcard_rounded,
              'Get ${offer['free_quantity'] ?? 0} × ${_productName(offer['free_product_id'])} FREE',
            ),
          ] else if (offer['product_id'] != null &&
              offer['product_id']
                  .toString()
                  .isNotEmpty) ...[
            _infoRow(
              Icons.shopping_bag_outlined,
              'Product: ${_productName(offer['product_id'])}',
            ),
          ] else ...[
            _infoRow(
              Icons.shopping_bag_outlined,
              'Applies to all products',
            ),
          ],

          const SizedBox(height: 8),

          // ------------------------------------------------------
          // DATES
          // ------------------------------------------------------

          _infoRow(
            Icons.calendar_today_outlined,
            '$startDate → $endDate',
          ),

          if (minimumOrder > 0) ...[
            const SizedBox(height: 8),

            _infoRow(
              Icons.shopping_cart_outlined,
              'Minimum order: Rs. ${_formatMoney(minimumOrder)}',
            ),
          ],

          if (offerType == 'discount' &&
              _toDouble(
                    offer['maximum_discount'],
                  ) >
                  0) ...[
            const SizedBox(height: 8),

            _infoRow(
              Icons.price_check_rounded,
              'Maximum discount: Rs. ${_formatMoney(_toDouble(offer['maximum_discount']))}',
            ),
          ],

          const SizedBox(height: 15),

          const Divider(
            color: border,
            height: 1,
          ),

          const SizedBox(height: 10),

          // ------------------------------------------------------
          // ACTIONS
          // ------------------------------------------------------

          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: () {
                    _toggleOffer(offer);
                  },
                  icon: Icon(
                    isActive
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: orange,
                    size: 18,
                  ),
                  label: Text(
                    isActive
                        ? 'Deactivate'
                        : 'Activate',
                    style: const TextStyle(
                      color: orange,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

              IconButton(
                onPressed: () {
                  _deleteOffer(offer);
                },
                tooltip: 'Delete',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INFO ROW
  // ============================================================

  Widget _infoRow(
    IconData icon,
    String text,
  ) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: orange,
          size: 16,
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: grey,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // OFFER VALUE TEXT
  // ============================================================

  String _offerValueText(
    Map<String, dynamic> offer,
  ) {
    final String type =
        offer['offer_type']?.toString() ??
            'discount';

    if (type == 'buy_x_get_y') {
      final int buy = int.tryParse(
            offer['buy_quantity']
                    ?.toString() ??
                '',
          ) ??
          0;

      final int free = int.tryParse(
            offer['free_quantity']
                    ?.toString() ??
                '',
          ) ??
          0;

      return 'BUY $buy GET $free FREE';
    }

    final String discountType =
        offer['discount_type']?.toString() ??
            'percentage';

    final double value =
        _toDouble(
      offer['discount_value'],
    );

    if (discountType == 'percentage') {
      return '${value.toStringAsFixed(0)}% OFF';
    }

    return 'Rs. ${_formatMoney(value)} OFF';
  }

  // ============================================================
  // OFFER TYPE TEXT
  // ============================================================

  String _offerTypeText(
    Map<String, dynamic> offer,
  ) {
    final String type =
        offer['offer_type']?.toString() ??
            'discount';

    if (type == 'buy_x_get_y') {
      return 'BUY X GET Y FREE';
    }

    return 'DISCOUNT OFFER';
  }

  // ============================================================
  // PRODUCT NAME
  // ============================================================

  String _productName(
    dynamic productId,
  ) {
    if (productId == null) {
      return 'Unknown product';
    }

    final String id =
        productId.toString();

    for (final product in _products) {
      if (product['id']?.toString() == id) {
        return product['name']?.toString() ??
            'Unknown product';
      }
    }

    return 'Unknown product';
  }

  // ============================================================
  // ACTIVE BADGE
  // ============================================================

  Widget _activeBadge(
    bool active,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: active
            ? orange.withOpacity(.12)
            : Colors.white10,
        borderRadius:
            BorderRadius.circular(8),
      ),
      child: Text(
        active
            ? 'ACTIVE'
            : 'INACTIVE',
        style: TextStyle(
          color: active
              ? orange
              : grey,
          fontSize: 8,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  // ============================================================
  // FIELD
  // ============================================================

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: grey,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 7),

        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: const TextStyle(
            color: white,
          ),
          decoration: _inputDecoration(hint),
        ),
      ],
    );
  }

  // ============================================================
  // INPUT DECORATION
  // ============================================================

  InputDecoration _inputDecoration(
    String hint,
  ) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Colors.white30,
        fontSize: 12,
      ),
      filled: true,
      fillColor: black,
      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      enabledBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(12),
        borderSide:
            const BorderSide(
          color: border,
        ),
      ),
      focusedBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(12),
        borderSide:
            const BorderSide(
          color: orange,
        ),
      ),
    );
  }

  // ============================================================
  // DATE BUTTON
  // ============================================================

  Widget _dateButton({
    required String title,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius:
          BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding:
            const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        decoration: BoxDecoration(
          color: black,
          borderRadius:
              BorderRadius.circular(12),
          border: Border.all(
            color: border,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_month_rounded,
              color: orange,
              size: 20,
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Text(
                date == null
                    ? title
                    : '$title: ${_formatDate(date)}',
                style: TextStyle(
                  color: date == null
                      ? grey
                      : white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const Icon(
              Icons.chevron_right_rounded,
              color: grey,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // FORMAT DATE
  // ============================================================

  String _formatDate(
    dynamic value,
  ) {
    if (value == null) {
      return 'Unknown';
    }

    try {
      final DateTime date =
          DateTime.parse(
        value.toString(),
      ).toLocal();

      final String day = date.day
          .toString()
          .padLeft(2, '0');

      final String month = date.month
          .toString()
          .padLeft(2, '0');

      final String year =
          date.year.toString();

      return '$day/$month/$year';
    } catch (_) {
      return value.toString();
    }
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
                  style: const TextStyle(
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
  // BUILD
  // ============================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor: black,

      appBar: AppBar(
        backgroundColor: black,
        elevation: 0,
        title: const Text(
          'Offers & Deals',
          style: TextStyle(
            color: white,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        iconTheme:
            const IconThemeData(
          color: white,
        ),
        actions: [
          IconButton(
            onPressed:
                _isLoading
                    ? null
                    : _loadData,
            icon: const Icon(
              Icons.refresh_rounded,
              color: white,
            ),
          ),
        ],
      ),

      floatingActionButton:
          FloatingActionButton(
        backgroundColor: orange,
        foregroundColor: white,
        onPressed: _showOfferForm,
        child: const Icon(
          Icons.add_rounded,
          size: 28,
        ),
      ),

      body: RefreshIndicator(
        color: orange,
        backgroundColor: cardBlack,
        onRefresh: _loadData,
        child: _isLoading
            ? const Center(
                child:
                    CircularProgressIndicator(
                  color: orange,
                ),
              )
            : _offers.isEmpty
                ? ListView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height:
                            MediaQuery.of(context)
                                    .size
                                    .height *
                                .35,
                      ),

                      const Icon(
                        Icons
                            .local_offer_outlined,
                        color:
                            Colors.white24,
                        size: 55,
                      ),

                      const SizedBox(
                        height: 14,
                      ),

                      const Center(
                        child: Text(
                          'No offers yet',
                          style: TextStyle(
                            color: white,
                            fontSize: 16,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 6,
                      ),

                      const Center(
                        child: Text(
                          'Create your first offer using +',
                          style: TextStyle(
                            color: grey,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding:
                        const EdgeInsets
                            .fromLTRB(
                      16,
                      16,
                      16,
                      100,
                    ),
                    itemCount:
                        _offers.length,
                    itemBuilder:
                        (
                      context,
                      index,
                    ) {
                      return _offerCard(
                        _offers[index],
                      );
                    },
                  ),
      ),
    );
  }
}

