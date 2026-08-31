import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OwnerProductsScreen extends StatefulWidget {
  const OwnerProductsScreen({super.key});

  @override
  State<OwnerProductsScreen> createState() =>
      _OwnerProductsScreenState();
}

class _OwnerProductsScreenState extends State<OwnerProductsScreen> {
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
  // SEARCH
  // ============================================================

  final TextEditingController searchController =
      TextEditingController();

  // ============================================================
  // STATE
  // ============================================================

  bool isLoading = true;
  bool _dialogOpen = false;
  bool _stockDialogOpen = false;

  List<Map<String, dynamic>> products = [];

  String selectedCategory = 'All';

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    searchController.addListener(_onSearchChanged);

    _loadProducts();
  }

  void _onSearchChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    searchController.removeListener(_onSearchChanged);
    searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // LOAD PRODUCTS
  // ============================================================

  Future<void> _loadProducts() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final response = await _supabase
          .from('products')
          .select()
          .order('created_at', ascending: false);

      if (!mounted) return;

      final loadedProducts =
          List<Map<String, dynamic>>.from(response);

      setState(() {
        products = loadedProducts;
        isLoading = false;

        if (selectedCategory != 'All' &&
            !loadedProducts.any(
              (p) =>
                  p['category']?.toString().trim() ==
                  selectedCategory,
            )) {
          selectedCategory = 'All';
        }
      });
    } catch (e) {
      debugPrint('OWNER PRODUCTS LOAD ERROR: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      _showMessage(
        'Could not load products.',
        isError: true,
      );
    }
  }

  // ============================================================
  // CATEGORIES
  // ============================================================

  List<String> get categories {
    final values = products
        .map(
          (product) =>
              product['category']?.toString().trim() ?? '',
        )
        .where((category) => category.isNotEmpty)
        .toSet()
        .toList();

    values.sort();

    return ['All', ...values];
  }

  // ============================================================
  // FILTERED PRODUCTS
  // ============================================================

  List<Map<String, dynamic>> get filteredProducts {
    final search =
        searchController.text.trim().toLowerCase();

    return products.where((product) {
      final name =
          product['name']?.toString().toLowerCase() ?? '';

      final description =
          product['description']?.toString().toLowerCase() ?? '';

      final category =
          product['category']?.toString().trim() ?? '';

      final matchesSearch =
          search.isEmpty ||
          name.contains(search) ||
          description.contains(search) ||
          category.toLowerCase().contains(search);

      final matchesCategory =
          selectedCategory == 'All' ||
          category == selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  // ============================================================
  // STOCK HELPER
  // ============================================================

  int _stockQuantity(Map<String, dynamic> product) {
    final value = product['stock_quantity'];

    if (value is int) return value;

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  // ============================================================
  // PRICE HELPER
  // ============================================================

  double _price(Map<String, dynamic> product) {
    final value = product['price'];

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  // ============================================================
  // INVENTORY STATS
  // ============================================================

  int get totalStock {
    return products.fold<int>(
      0,
      (total, product) =>
          total + _stockQuantity(product),
    );
  }

  int get availableProducts {
    return products.where((product) {
      return product['is_available'] == true &&
          _stockQuantity(product) > 0;
    }).length;
  }

  int get outOfStockProducts {
    return products.where((product) {
      return _stockQuantity(product) <= 0;
    }).length;
  }

  int get lowStockProducts {
    return products.where((product) {
      final stock = _stockQuantity(product);

      return stock > 0 && stock <= 5;
    }).length;
  }

  // ============================================================
  // ADD PRODUCT
  // ============================================================

  Future<void> _addProduct() async {
    if (_dialogOpen) return;

    final result = await _showProductDialog();

    if (result == null || !mounted) return;

    try {
      await _supabase.from('products').insert({
        'name': result['name'],
        'description': result['description'],
        'category': result['category'],
        'price': result['price'],
        'image_url': result['image_url'],
        'is_available': result['is_available'],
        'stock_quantity': result['stock_quantity'],
      });

      await _loadProducts();

      if (!mounted) return;

      _showMessage('Product added successfully.');
    } catch (e) {
      debugPrint('ADD PRODUCT ERROR: $e');

      if (!mounted) return;

      _showMessage(
        'Could not add product.',
        isError: true,
      );
    }
  }

  // ============================================================
  // EDIT PRODUCT
  // ============================================================

  Future<void> _editProduct(
    Map<String, dynamic> product,
  ) async {
    if (_dialogOpen) return;

    final result = await _showProductDialog(
      product: product,
    );

    if (result == null || !mounted) return;

    try {
      await _supabase
          .from('products')
          .update({
        'name': result['name'],
        'description': result['description'],
        'category': result['category'],
        'price': result['price'],
        'image_url': result['image_url'],
        'is_available': result['is_available'],
        'stock_quantity': result['stock_quantity'],
      })
          .eq('id', product['id']);

      await _loadProducts();

      if (!mounted) return;

      _showMessage('Product updated successfully.');
    } catch (e) {
      debugPrint('EDIT PRODUCT ERROR: $e');

      if (!mounted) return;

      _showMessage(
        'Could not update product.',
        isError: true,
      );
    }
  }

  // ============================================================
  // DELETE PRODUCT
  // ============================================================

  Future<void> _deleteProduct(
    Map<String, dynamic> product,
  ) async {
    if (!mounted) return;

    final name =
        product['name']?.toString() ?? 'this product';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardBlack,
          title: const Text(
            'Delete Product?',
            style: TextStyle(
              color: white,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Text(
            'Are you sure you want to delete "$name"?',
            style: const TextStyle(
              color: grey,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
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
                Navigator.of(dialogContext).pop(true);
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
          .from('products')
          .delete()
          .eq('id', product['id']);

      await _loadProducts();

      if (!mounted) return;

      _showMessage('Product deleted.');
    } catch (e) {
      debugPrint('DELETE PRODUCT ERROR: $e');

      if (!mounted) return;

      _showMessage(
        'Could not delete product.',
        isError: true,
      );
    }
  }

  // ============================================================
  // TOGGLE AVAILABILITY
  // ============================================================

  Future<void> _toggleAvailability(
    Map<String, dynamic> product,
  ) async {
    final current =
        product['is_available'] == true;

    final stock = _stockQuantity(product);

    if (!current && stock <= 0) {
      _showMessage(
        'Add stock before making this product available.',
        isError: true,
      );
      return;
    }

    final newValue = !current;

    try {
      await _supabase
          .from('products')
          .update({
        'is_available': newValue,
      })
          .eq('id', product['id']);

      await _loadProducts();

      if (!mounted) return;

      _showMessage(
        newValue
            ? 'Product is now available.'
            : 'Product is now unavailable.',
      );
    } catch (e) {
      debugPrint(
        'TOGGLE AVAILABILITY ERROR: $e',
      );

      if (!mounted) return;

      _showMessage(
        'Could not update availability.',
        isError: true,
      );
    }
  }

  // ============================================================
  // UPDATE STOCK
  // ============================================================

  Future<void> _updateStock(
    Map<String, dynamic> product,
  ) async {
    if (_stockDialogOpen) return;

    _stockDialogOpen = true;

    final currentStock = _stockQuantity(product);

    int? result;

    try {
      result = await showDialog<int>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return _StockDialog(
            initialStock: currentStock,
          );
        },
      );
    } finally {
      _stockDialogOpen = false;
    }

    if (result == null) return;

    try {
      final Map<String, dynamic> updateData = {
        'stock_quantity': result,
      };

      if (result == 0) {
        updateData['is_available'] = false;
      }

      await _supabase
          .from('products')
          .update(updateData)
          .eq('id', product['id']);

      await _loadProducts();

      if (!mounted) return;

      _showMessage(
        result == 0
            ? 'Stock updated. Product is now out of stock.'
            : 'Stock updated to $result.',
      );
    } catch (e) {
      debugPrint('UPDATE STOCK ERROR: $e');

      if (!mounted) return;

      _showMessage(
        'Could not update stock.',
        isError: true,
      );
    }
  }

  // ============================================================
  // PRODUCT DIALOG
  // ============================================================

  Future<Map<String, dynamic>?> _showProductDialog({
    Map<String, dynamic>? product,
  }) async {
    if (_dialogOpen) return null;

    _dialogOpen = true;

    final isEditing = product != null;

    Map<String, dynamic>? result;

    try {
      result = await showDialog<Map<String, dynamic>>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return _ProductDialog(
            product: product,
            isEditing: isEditing,
          );
        },
      );
    } finally {
      _dialogOpen = false;
    }

    return result;
  }

  // ============================================================
  // PRODUCT CARD
  // ============================================================

  Widget _productCard(
    Map<String, dynamic> product,
  ) {
    final name =
        product['name']?.toString() ?? 'Unnamed';

    final description =
        product['description']?.toString() ?? '';

    final category =
        product['category']?.toString() ?? '';

    final imageUrl =
        product['image_url']?.toString().trim() ?? '';

    final stock = _stockQuantity(product);

    final price = _price(product);

    final manuallyAvailable =
        product['is_available'] == true;

    final isAvailable =
        manuallyAvailable && stock > 0;

    final isOutOfStock = stock <= 0;

    final isLowStock =
        stock > 0 && stock <= 5;

    return Container(
      margin: const EdgeInsets.only(
        bottom: 13,
      ),
      decoration: BoxDecoration(
        color: cardBlack,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: isOutOfStock
              ? Colors.redAccent.withOpacity(.30)
              : border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _productImage(imageUrl),

            const SizedBox(width: 13),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 2,
                          overflow:
                              TextOverflow.ellipsis,
                          style:
                              const TextStyle(
                            color: white,
                            fontSize: 14,
                            fontWeight:
                                FontWeight.w900,
                          ),
                        ),
                      ),

                      PopupMenuButton<String>(
                        color: cardBlack,
                        icon: const Icon(
                          Icons.more_vert,
                          color: grey,
                          size: 20,
                        ),
                        onSelected: (value) {
                          if (value == 'edit') {
                            _editProduct(product);
                          } else if (value == 'stock') {
                            _updateStock(product);
                          } else if (value == 'delete') {
                            _deleteProduct(product);
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  color: orange,
                                  size: 18,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Edit Product',
                                  style: TextStyle(
                                    color: white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'stock',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.inventory_2_outlined,
                                  color: orange,
                                  size: 18,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Update Stock',
                                  style: TextStyle(
                                    color: white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  color:
                                      Colors.redAccent,
                                  size: 18,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Delete',
                                  style: TextStyle(
                                    color: white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow:
                          TextOverflow.ellipsis,
                      style:
                          const TextStyle(
                        color: grey,
                        fontSize: 10,
                        height: 1.35,
                      ),
                    ),
                  ],

                  const SizedBox(height: 8),

                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: [
                      if (category.trim().isNotEmpty)
                        _smallBadge(
                          category,
                          Icons.category_outlined,
                        ),

                      _smallBadge(
                        'Rs. ${price.toStringAsFixed(0)}',
                        Icons.payments_outlined,
                      ),

                      _stockBadge(stock),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(
                        child: _availabilityText(
                          isAvailable: isAvailable,
                          isOutOfStock:
                              isOutOfStock,
                          isLowStock:
                              isLowStock,
                          stock: stock,
                        ),
                      ),

                      InkWell(
                        borderRadius:
                            BorderRadius.circular(9),
                        onTap: () =>
                            _updateStock(product),
                        child: Container(
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal: 9,
                            vertical: 7,
                          ),
                          decoration:
                              BoxDecoration(
                            color:
                                orange.withOpacity(.10),
                            borderRadius:
                                BorderRadius.circular(9),
                          ),
                          child: const Row(
                            mainAxisSize:
                                MainAxisSize.min,
                            children: [
                              Icon(
                                Icons
                                    .inventory_2_outlined,
                                color: orange,
                                size: 14,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'STOCK',
                                style:
                                    TextStyle(
                                  color: orange,
                                  fontSize: 8,
                                  fontWeight:
                                      FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(width: 8),

                      Switch(
                        value: isAvailable,
                        activeThumbColor: orange,
                        onChanged: isOutOfStock
                            ? null
                            : (_) =>
                                _toggleAvailability(
                                  product,
                                ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // AVAILABILITY TEXT
  // ============================================================

  Widget _availabilityText({
    required bool isAvailable,
    required bool isOutOfStock,
    required bool isLowStock,
    required int stock,
  }) {
    if (isOutOfStock) {
      return const Text(
        'OUT OF STOCK',
        style: TextStyle(
          color: Colors.redAccent,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: .6,
        ),
      );
    }

    if (isLowStock) {
      return Text(
        'LOW STOCK • $stock LEFT',
        style: const TextStyle(
          color: Colors.amber,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: .5,
        ),
      );
    }

    if (isAvailable) {
      return Text(
        'AVAILABLE • $stock IN STOCK',
        style: const TextStyle(
          color: Colors.greenAccent,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: .5,
        ),
      );
    }

    return Text(
      'UNAVAILABLE • $stock IN STOCK',
      style: const TextStyle(
        color: Colors.redAccent,
        fontSize: 9,
        fontWeight: FontWeight.w900,
        letterSpacing: .5,
      ),
    );
  }

  // ============================================================
  // STOCK BADGE
  // ============================================================

  Widget _stockBadge(int stock) {
    final outOfStock = stock <= 0;
    final lowStock = stock > 0 && stock <= 5;

    final color = outOfStock
        ? Colors.redAccent
        : lowStock
            ? Colors.amber
            : Colors.greenAccent;

    final text = outOfStock
        ? 'OUT OF STOCK'
        : 'Stock: $stock';

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(.08),
        borderRadius:
            BorderRadius.circular(7),
        border: Border.all(
          color: color.withOpacity(.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            outOfStock
                ? Icons.remove_shopping_cart_outlined
                : Icons.inventory_2_outlined,
            color: color,
            size: 12,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SAFE PRODUCT IMAGE
  // ============================================================

  Widget _productImage(String imageUrl) {
    final uri = Uri.tryParse(imageUrl);

    final validUrl =
        imageUrl.isNotEmpty &&
        uri != null &&
        (uri.scheme == 'http' ||
            uri.scheme == 'https') &&
        uri.host.isNotEmpty;

    return ClipRRect(
      borderRadius:
          BorderRadius.circular(13),
      child: Container(
        width: 92,
        height: 92,
        color: black,
        child: !validUrl
            ? const Icon(
                Icons.image_not_supported_outlined,
                color: Colors.white24,
                size: 30,
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder:
                    (context, error, stackTrace) {
                  return const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white24,
                    size: 30,
                  );
                },
                loadingBuilder:
                    (context, child, progress) {
                  if (progress == null) {
                    return child;
                  }

                  return const Center(
                    child:
                        CircularProgressIndicator(
                      color: orange,
                      strokeWidth: 2,
                    ),
                  );
                },
              ),
      ),
    );
  }

  // ============================================================
  // SMALL BADGE
  // ============================================================

  Widget _smallBadge(
    String text,
    IconData icon,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: black,
        borderRadius:
            BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: orange,
            size: 12,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style:
                const TextStyle(
              color: grey,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.symmetric(
          vertical: 70,
        ),
        child: Column(
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              color: Colors.white24,
              size: 55,
            ),

            const SizedBox(height: 14),

            const Text(
              'No products found',
              style: TextStyle(
                color: white,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              'Add your first SHIN product.',
              style: TextStyle(
                color: grey,
                fontSize: 11,
              ),
            ),

            const SizedBox(height: 18),

            ElevatedButton.icon(
              onPressed: _addProduct,
              icon: const Icon(
                Icons.add,
                size: 18,
              ),
              label: const Text(
                'ADD PRODUCT',
              ),
              style:
                  ElevatedButton.styleFrom(
                backgroundColor: orange,
                foregroundColor: black,
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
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
  // INVENTORY SUMMARY
  // ============================================================

  Widget _inventorySummary() {
    return Row(
      children: [
        Expanded(
          child: _inventoryCard(
            title: 'TOTAL STOCK',
            value: totalStock.toString(),
            icon:
                Icons.inventory_2_outlined,
          ),
        ),

        const SizedBox(width: 9),

        Expanded(
          child: _inventoryCard(
            title: 'LOW STOCK',
            value:
                lowStockProducts.toString(),
            icon:
                Icons.warning_amber_rounded,
            warning:
                lowStockProducts > 0,
          ),
        ),

        const SizedBox(width: 9),

        Expanded(
          child: _inventoryCard(
            title: 'OUT OF STOCK',
            value:
                outOfStockProducts.toString(),
            icon:
                Icons.remove_shopping_cart_outlined,
            danger:
                outOfStockProducts > 0,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // INVENTORY CARD
  // ============================================================

  Widget _inventoryCard({
    required String title,
    required String value,
    required IconData icon,
    bool warning = false,
    bool danger = false,
  }) {
    final color = danger
        ? Colors.redAccent
        : warning
            ? Colors.amber
            : orange;

    return Container(
      padding:
          const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBlack,
        borderRadius:
            BorderRadius.circular(14),
        border: Border.all(
          color: danger
              ? Colors.redAccent
                  .withOpacity(.22)
              : border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: color,
            size: 19,
          ),

          const SizedBox(height: 9),

          Text(
            value,
            style:
                const TextStyle(
              color: white,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            title,
            maxLines: 1,
            overflow:
                TextOverflow.ellipsis,
            style:
                const TextStyle(
              color: grey,
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: .3,
            ),
          ),
        ],
      ),
    );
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
        title: const Text(
          'PRODUCTS',
          style:
              TextStyle(
            color: white,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: .8,
          ),
        ),
        actions: [
          IconButton(
            onPressed:
                isLoading
                    ? null
                    : _loadProducts,
            tooltip: 'Refresh',
            icon: const Icon(
              Icons.refresh_rounded,
              color: white,
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),

      // ========================================================
      // ADD BUTTON
      // ========================================================

      floatingActionButton:
          FloatingActionButton.extended(
        onPressed: _addProduct,
        backgroundColor: orange,
        foregroundColor: black,
        icon: const Icon(Icons.add),
        label: const Text(
          'ADD PRODUCT',
          style:
              TextStyle(
            fontWeight:
                FontWeight.w900,
            letterSpacing: .3,
          ),
        ),
      ),

      // ========================================================
      // BODY
      // ========================================================

      body: RefreshIndicator(
        color: orange,
        backgroundColor: cardBlack,
        onRefresh: _loadProducts,
        child: isLoading
            ? const Center(
                child:
                    CircularProgressIndicator(
                  color: orange,
                ),
              )
            : SingleChildScrollView(
                physics:
                    const AlwaysScrollableScrollPhysics(),
                padding:
                    const EdgeInsets.fromLTRB(
                  18,
                  12,
                  18,
                  100,
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Manage your menu & inventory',
                      style:
                          TextStyle(
                        color: grey,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 4),

                    const Text(
                      'SHIN PRODUCTS',
                      style:
                          TextStyle(
                        color: white,
                        fontSize: 26,
                        fontWeight:
                            FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 18),

                    _inventorySummary(),

                    const SizedBox(height: 18),

                    // ==================================================
                    // SEARCH
                    // ==================================================

                    TextField(
                      controller:
                          searchController,
                      style:
                          const TextStyle(
                        color: white,
                        fontSize: 12,
                      ),
                      cursorColor: orange,
                      decoration:
                          InputDecoration(
                        hintText:
                            'Search products...',
                        hintStyle:
                            const TextStyle(
                          color:
                              Colors.white30,
                          fontSize: 12,
                        ),
                        prefixIcon:
                            const Icon(
                          Icons.search_rounded,
                          color: orange,
                          size: 20,
                        ),
                        suffixIcon:
                            searchController
                                    .text
                                    .isNotEmpty
                                ? IconButton(
                                    onPressed:
                                        () {
                                      searchController
                                          .clear();
                                    },
                                    icon:
                                        const Icon(
                                      Icons.close,
                                      color: grey,
                                      size: 18,
                                    ),
                                  )
                                : null,
                        filled: true,
                        fillColor: cardBlack,
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(14),
                          borderSide:
                              const BorderSide(
                            color: border,
                          ),
                        ),
                        enabledBorder:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(14),
                          borderSide:
                              const BorderSide(
                            color: border,
                          ),
                        ),
                        focusedBorder:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(14),
                          borderSide:
                              const BorderSide(
                            color: orange,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ==================================================
                    // CATEGORY
                    // ==================================================

                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection:
                            Axis.horizontal,
                        children:
                            categories.map(
                          (category) {
                            final selected =
                                selectedCategory ==
                                    category;

                            return Padding(
                              padding:
                                  const EdgeInsets
                                      .only(
                                right: 8,
                              ),
                              child:
                                  ChoiceChip(
                                label: Text(
                                  category,
                                  style:
                                      TextStyle(
                                    color: selected
                                        ? black
                                        : white,
                                    fontSize: 10,
                                    fontWeight:
                                        FontWeight
                                            .w800,
                                  ),
                                ),
                                selected:
                                    selected,
                                selectedColor:
                                    orange,
                                backgroundColor:
                                    cardBlack,
                                side:
                                    BorderSide(
                                  color: selected
                                      ? orange
                                      : border,
                                ),
                                onSelected:
                                    (_) {
                                  setState(() {
                                    selectedCategory =
                                        category;
                                  });
                                },
                              ),
                            );
                          },
                        ).toList(),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment
                              .spaceBetween,
                      children: [
                        Text(
                          '${filteredProducts.length} PRODUCTS',
                          style:
                              const TextStyle(
                            color: grey,
                            fontSize: 10,
                            fontWeight:
                                FontWeight.w800,
                            letterSpacing: .5,
                          ),
                        ),
                        Text(
                          '$availableProducts available',
                          style:
                              const TextStyle(
                            color:
                                Colors.greenAccent,
                            fontSize: 10,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    if (filteredProducts.isEmpty)
                      _emptyState()
                    else
                      ...filteredProducts.map(
                        (product) =>
                            _productCard(product),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

// ============================================================================
// PRODUCT DIALOG
// ============================================================================

class _ProductDialog extends StatefulWidget {
  final Map<String, dynamic>? product;
  final bool isEditing;

  const _ProductDialog({
    required this.product,
    required this.isEditing,
  });

  @override
  State<_ProductDialog> createState() =>
      _ProductDialogState();
}

class _ProductDialogState
    extends State<_ProductDialog> {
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
  // STORAGE
  // ============================================================

  static const String storageBucket =
      'product-images';

  // ============================================================
  // CONTROLLERS
  // ============================================================

  late final TextEditingController nameController;
  late final TextEditingController descriptionController;
  late final TextEditingController categoryController;
  late final TextEditingController priceController;
  late final TextEditingController stockController;
  late final TextEditingController imageController;

  // ============================================================
  // FORM
  // ============================================================

  final GlobalKey<FormState> _formKey =
      GlobalKey<FormState>();

  // ============================================================
  // STATE
  // ============================================================

  late bool isAvailable;

  PlatformFile? selectedImageFile;

  bool isUploadingImage = false;

  bool _changingImageInternally = false;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    nameController = TextEditingController(
      text: product?['name']?.toString() ?? '',
    );

    descriptionController =
        TextEditingController(
      text:
          product?['description']?.toString() ?? '',
    );

    categoryController =
        TextEditingController(
      text:
          product?['category']?.toString() ?? '',
    );

    priceController = TextEditingController(
      text:
          product?['price']?.toString() ?? '',
    );

    stockController = TextEditingController(
      text:
          product?['stock_quantity']?.toString() ??
              '0',
    );

    imageController = TextEditingController(
      text:
          product?['image_url']?.toString() ?? '',
    );

    isAvailable =
        product?['is_available'] == true;

    final stock = int.tryParse(
          stockController.text.trim(),
        ) ??
        0;

    if (stock <= 0) {
      isAvailable = false;
    }

    stockController.addListener(
      _stockChanged,
    );

    imageController.addListener(
      _imageUrlChanged,
    );
  }

  // ============================================================
  // STOCK LISTENER
  // ============================================================

  void _stockChanged() {
    final stock = int.tryParse(
          stockController.text.trim(),
        ) ??
        0;

    if (stock <= 0 && isAvailable) {
      if (!mounted) return;

      setState(() {
        isAvailable = false;
      });
    }
  }

  // ============================================================
  // IMAGE URL LISTENER
  // ============================================================

  void _imageUrlChanged() {
    if (_changingImageInternally) return;

    if (imageController.text.trim().isNotEmpty &&
        selectedImageFile != null) {
      if (!mounted) return;

      setState(() {
        selectedImageFile = null;
      });
    } else {
      if (mounted) {
        setState(() {});
      }
    }
  }

  // ============================================================
  // PICK IMAGE FROM LAPTOP
  // ============================================================

  Future<void> _pickImage() async {
    if (isUploadingImage) return;

    try {
      final result =
          await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );

      if (result == null ||
          result.files.isEmpty) {
        return;
      }

      final file = result.files.first;

      if (file.bytes == null) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not read the selected image.',
            ),
          ),
        );

        return;
      }

      _changingImageInternally = true;

      imageController.clear();

      _changingImageInternally = false;

      if (!mounted) return;

      setState(() {
        selectedImageFile = file;
      });
    } catch (e) {
      debugPrint('IMAGE PICK ERROR: $e');

      _changingImageInternally = false;

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not select image.',
          ),
        ),
      );
    }
  }

  // ============================================================
  // CONTENT TYPE
  // ============================================================

  String _contentTypeFromExtension(
    String extension,
  ) {
    switch (extension.toLowerCase()) {
      case 'png':
        return 'image/png';

      case 'webp':
        return 'image/webp';

      case 'gif':
        return 'image/gif';

      case 'bmp':
        return 'image/bmp';

      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  // ============================================================
  // UPLOAD IMAGE
  // ============================================================

  Future<String?> _uploadSelectedImage() async {
    final file = selectedImageFile;

    if (file == null || file.bytes == null) {
      return null;
    }

    try {
      if (mounted) {
        setState(() {
          isUploadingImage = true;
        });
      }

      final extension =
          (file.extension ?? 'jpg').toLowerCase();

      final safeExtension =
          extension == 'jpeg' ||
                  extension == 'jpg' ||
                  extension == 'png' ||
                  extension == 'webp' ||
                  extension == 'gif' ||
                  extension == 'bmp'
              ? extension
              : 'jpg';

      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')}';

      final filePath =
          'products/$fileName';

      await Supabase.instance.client.storage
          .from(storageBucket)
          .uploadBinary(
        filePath,
        file.bytes!,
        fileOptions: FileOptions(
          contentType:
              _contentTypeFromExtension(
            safeExtension,
          ),
          upsert: false,
        ),
      );

      final publicUrl =
          Supabase.instance.client.storage
              .from(storageBucket)
              .getPublicUrl(filePath);

      return publicUrl;
    } catch (e) {
      debugPrint(
        'PRODUCT IMAGE UPLOAD ERROR: $e',
      );

      return null;
    } finally {
      if (mounted) {
        setState(() {
          isUploadingImage = false;
        });
      }
    }
  }

  // ============================================================
  // REMOVE SELECTED IMAGE
  // ============================================================

  void _removeSelectedImage() {
    if (selectedImageFile == null) return;

    setState(() {
      selectedImageFile = null;
    });
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    stockController.removeListener(
      _stockChanged,
    );

    imageController.removeListener(
      _imageUrlChanged,
    );

    nameController.dispose();
    descriptionController.dispose();
    categoryController.dispose();
    priceController.dispose();
    stockController.dispose();
    imageController.dispose();

    super.dispose();
  }

  // ============================================================
  // SUBMIT
  // ============================================================

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (isUploadingImage) return;

    final price = double.parse(
      priceController.text.trim(),
    );

    final stock = int.parse(
      stockController.text.trim(),
    );

    final finalAvailability =
        stock > 0 && isAvailable;

    String imageUrl =
        imageController.text.trim();

    // ----------------------------------------------------------
    // UPLOAD LAPTOP IMAGE IF SELECTED
    // ----------------------------------------------------------

    if (selectedImageFile != null) {
      final uploadedUrl =
          await _uploadSelectedImage();

      if (uploadedUrl == null) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not upload image. Check your Supabase Storage bucket.',
            ),
          ),
        );

        return;
      }

      imageUrl = uploadedUrl;
    }

    // ----------------------------------------------------------
    // RETURN PRODUCT DATA
    // ----------------------------------------------------------

    if (!mounted) return;

    Navigator.of(context).pop({
      'name': nameController.text.trim(),
      'description':
          descriptionController.text.trim(),
      'category':
          categoryController.text.trim(),
      'price': price,
      'stock_quantity': stock,
      'image_url': imageUrl,
      'is_available':
          finalAvailability,
    });
  }

  // ============================================================
  // FIELD
  // ============================================================

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: const TextStyle(
        color: white,
        fontSize: 13,
      ),
      cursorColor: orange,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(
          icon,
          color: orange,
          size: 19,
        ),
        labelStyle:
            const TextStyle(
          color: grey,
          fontSize: 12,
        ),
        floatingLabelStyle:
            const TextStyle(
          color: orange,
          fontSize: 12,
        ),
        hintStyle:
            const TextStyle(
          color: Colors.white30,
          fontSize: 11,
        ),
        errorStyle:
            const TextStyle(
          color: Colors.redAccent,
          fontSize: 10,
        ),
        filled: true,
        fillColor: black,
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
            width: 1.4,
          ),
        ),
        errorBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(12),
          borderSide:
              const BorderSide(
            color: Colors.redAccent,
          ),
        ),
        focusedErrorBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(12),
          borderSide:
              const BorderSide(
            color: Colors.redAccent,
            width: 1.4,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // IMAGE PREVIEW
  // ============================================================

  Widget _imagePreview() {
    final url =
        imageController.text.trim();

    // ----------------------------------------------------------
    // LAPTOP IMAGE
    // ----------------------------------------------------------

    if (selectedImageFile?.bytes != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius:
                BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              height: 170,
              color: black,
              child: Image.memory(
                selectedImageFile!.bytes!,
                fit: BoxFit.cover,
              ),
            ),
          ),

          Positioned(
            top: 8,
            right: 8,
            child: Material(
              color: Colors.black.withOpacity(.65),
              borderRadius:
                  BorderRadius.circular(20),
              child: InkWell(
                borderRadius:
                    BorderRadius.circular(20),
                onTap:
                    _removeSelectedImage,
                child: const Padding(
                  padding:
                      EdgeInsets.all(7),
                  child: Icon(
                    Icons.close,
                    color: white,
                    size: 17,
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            left: 8,
            bottom: 8,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color:
                    Colors.black.withOpacity(.70),
                borderRadius:
                    BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize:
                    MainAxisSize.min,
                children: [
                  Icon(
                    Icons.upload_file_rounded,
                    color: orange,
                    size: 14,
                  ),
                  SizedBox(width: 5),
                  Text(
                    'LAPTOP IMAGE',
                    style: TextStyle(
                      color: white,
                      fontSize: 8,
                      fontWeight:
                          FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    // ----------------------------------------------------------
    // URL IMAGE
    // ----------------------------------------------------------

    final uri = Uri.tryParse(url);

    final validUrl =
        url.isNotEmpty &&
        uri != null &&
        (uri.scheme == 'http' ||
            uri.scheme == 'https') &&
        uri.host.isNotEmpty;

    if (validUrl) {
      return ClipRRect(
        borderRadius:
            BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          height: 170,
          color: black,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder:
                (context, error, stackTrace) {
              return const Center(
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    Icon(
                      Icons
                          .broken_image_outlined,
                      color:
                          Colors.white24,
                      size: 35,
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Could not load image',
                      style: TextStyle(
                        color: grey,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              );
            },
            loadingBuilder:
                (context, child, progress) {
              if (progress == null) {
                return child;
              }

              return const Center(
                child:
                    CircularProgressIndicator(
                  color: orange,
                  strokeWidth: 2,
                ),
              );
            },
          ),
        ),
      );
    }

    // ----------------------------------------------------------
    // NO IMAGE
    // ----------------------------------------------------------

    return Container(
      width: double.infinity,
      height: 120,
      decoration: BoxDecoration(
        color: black,
        borderRadius:
            BorderRadius.circular(14),
        border: Border.all(
          color: border,
        ),
      ),
      child: const Column(
        mainAxisAlignment:
            MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_outlined,
            color: Colors.white24,
            size: 34,
          ),
          SizedBox(height: 7),
          Text(
            'No image selected',
            style: TextStyle(
              color: grey,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STOCK STATUS
  // ============================================================

  Widget _stockStatus(int stock) {
    final Color color;
    final String text;
    final IconData icon;

    if (stock <= 0) {
      color = Colors.redAccent;
      text = 'OUT OF STOCK';
      icon = Icons.error_outline_rounded;
    } else if (stock <= 5) {
      color = Colors.amber;
      text = 'LOW STOCK • $stock LEFT';
      icon = Icons.warning_amber_rounded;
    } else {
      color = Colors.greenAccent;
      text = '$stock UNITS IN STOCK';
      icon = Icons.check_circle_outline_rounded;
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding:
            const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: color.withOpacity(.08),
          borderRadius:
              BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize:
              MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: color,
              size: 16,
            ),
            const SizedBox(width: 7),
            Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight:
                    FontWeight.w900,
                letterSpacing: .4,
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
  Widget build(BuildContext context) {
    final stock =
        int.tryParse(
              stockController.text.trim(),
            ) ??
            0;

    return AlertDialog(
      backgroundColor: cardBlack,
      title: Text(
        widget.isEditing
            ? 'Edit Product'
            : 'Add Product',
        style:
            const TextStyle(
          color: white,
          fontWeight: FontWeight.w900,
        ),
      ),
      content: SizedBox(
        width: 430,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                // ==================================================
                // NAME
                // ==================================================

                _field(
                  controller:
                      nameController,
                  label: 'Product Name',
                  hint:
                      'e.g. Spicy Chicken Ramen',
                  icon:
                      Icons.restaurant_menu,
                  validator: (value) {
                    if (value == null ||
                        value.trim().isEmpty) {
                      return 'Product name is required';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // ==================================================
                // DESCRIPTION
                // ==================================================

                _field(
                  controller:
                      descriptionController,
                  label: 'Description',
                  hint:
                      'Describe the product',
                  icon:
                      Icons.description_outlined,
                  maxLines: 3,
                ),

                const SizedBox(height: 12),

                // ==================================================
                // CATEGORY
                // ==================================================

                _field(
                  controller:
                      categoryController,
                  label: 'Category',
                  hint: 'e.g. Ramen',
                  icon:
                      Icons.category_outlined,
                  validator: (value) {
                    if (value == null ||
                        value.trim().isEmpty) {
                      return 'Category is required';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // ==================================================
                // PRICE
                // ==================================================

                _field(
                  controller:
                      priceController,
                  label: 'Price',
                  hint: 'e.g. 850',
                  icon:
                      Icons.payments_outlined,
                  keyboardType:
                      const TextInputType
                          .numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final price =
                        double.tryParse(
                      value?.trim() ?? '',
                    );

                    if (price == null ||
                        price < 0) {
                      return 'Enter a valid price';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // ==================================================
                // STOCK
                // ==================================================

                _field(
                  controller:
                      stockController,
                  label: 'Stock Quantity',
                  hint: 'e.g. 25',
                  icon:
                      Icons.inventory_2_outlined,
                  keyboardType:
                      TextInputType.number,
                  validator: (value) {
                    final stock =
                        int.tryParse(
                      value?.trim() ?? '',
                    );

                    if (stock == null ||
                        stock < 0) {
                      return 'Enter a valid stock quantity';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 7),

                _stockStatus(stock),

                const SizedBox(height: 14),

                // ==================================================
                // PRODUCT IMAGE
                // ==================================================

                const Align(
                  alignment:
                      Alignment.centerLeft,
                  child: Text(
                    'PRODUCT IMAGE',
                    style: TextStyle(
                      color: white,
                      fontSize: 12,
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // IMAGE PREVIEW
                _imagePreview(),

                const SizedBox(height: 10),

                // ==================================================
                // UPLOAD FROM LAPTOP
                // ==================================================

                SizedBox(
                  width: double.infinity,
                  child:
                      OutlinedButton.icon(
                    onPressed:
                        isUploadingImage
                            ? null
                            : _pickImage,
                    icon: const Icon(
                      Icons
                          .upload_file_rounded,
                      color: orange,
                      size: 19,
                    ),
                    label: Text(
                      isUploadingImage
                          ? 'UPLOADING...'
                          : 'UPLOAD FROM LAPTOP',
                      style:
                          const TextStyle(
                        color: orange,
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w900,
                      ),
                    ),
                    style:
                        OutlinedButton.styleFrom(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        vertical: 13,
                      ),
                      side:
                          const BorderSide(
                        color: orange,
                      ),
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius
                                .circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // ==================================================
                // OR
                // ==================================================

                Row(
                  children: [
                    const Expanded(
                      child: Divider(
                        color: border,
                      ),
                    ),
                    const Padding(
                      padding:
                          EdgeInsets
                              .symmetric(
                        horizontal: 10,
                      ),
                      child: Text(
                        'OR',
                        style:
                            TextStyle(
                          color: grey,
                          fontSize: 9,
                          fontWeight:
                              FontWeight
                                  .w800,
                        ),
                      ),
                    ),
                    const Expanded(
                      child: Divider(
                        color: border,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // ==================================================
                // IMAGE URL
                // ==================================================

                _field(
                  controller:
                      imageController,
                  label: 'Image URL',
                  hint:
                      'https://example.com/image.jpg',
                  icon:
                      Icons.link_rounded,
                  keyboardType:
                      TextInputType.url,
                  validator: (value) {
                    final text =
                        value?.trim() ?? '';

                    // Empty URL is allowed.
                    // This is useful when uploading
                    // from laptop instead.
                    if (text.isEmpty) {
                      return null;
                    }

                    final uri =
                        Uri.tryParse(text);

                    if (uri == null ||
                        (uri.scheme != 'http' &&
                            uri.scheme !=
                                'https') ||
                        uri.host.isEmpty) {
                      return 'Enter a valid image URL';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 7),

                const Align(
                  alignment:
                      Alignment.centerLeft,
                  child: Text(
                    'Paste an online image URL or upload an image from your laptop.',
                    style: TextStyle(
                      color: grey,
                      fontSize: 9,
                      height: 1.3,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // ==================================================
                // AVAILABILITY
                // ==================================================

                SwitchListTile(
                  contentPadding:
                      EdgeInsets.zero,
                  activeThumbColor:
                      orange,
                  title:
                      const Text(
                    'Available',
                    style:
                        TextStyle(
                      color: white,
                      fontSize: 13,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    stock <= 0
                        ? 'Product is out of stock.'
                        : isAvailable
                            ? 'Customers can order this product.'
                            : 'Product is hidden/unavailable.',
                    style:
                        const TextStyle(
                      color: grey,
                      fontSize: 10,
                    ),
                  ),
                  value:
                      isAvailable &&
                          stock > 0,
                  onChanged: stock <= 0
                      ? null
                      : (value) {
                          setState(() {
                            isAvailable =
                                value;
                          });
                        },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: isUploadingImage
              ? null
              : () {
                  Navigator.of(context)
                      .pop();
                },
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

        ElevatedButton(
          onPressed:
              isUploadingImage
                  ? null
                  : _submit,
          style:
              ElevatedButton.styleFrom(
            backgroundColor: orange,
            foregroundColor: black,
            elevation: 0,
          ),
          child: isUploadingImage
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child:
                      CircularProgressIndicator(
                    strokeWidth: 2,
                    color: black,
                  ),
                )
              : Text(
                  widget.isEditing
                      ? 'SAVE'
                      : 'ADD',
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w900,
                  ),
                ),
        ),
      ],
    );
  }
}

// ============================================================================
// STOCK DIALOG
// ============================================================================

class _StockDialog extends StatefulWidget {
  final int initialStock;

  const _StockDialog({
    required this.initialStock,
  });

  @override
  State<_StockDialog> createState() =>
      _StockDialogState();
}

class _StockDialogState
    extends State<_StockDialog> {
  static const Color black = Color(0xFF090909);
  static const Color cardBlack = Color(0xFF151515);
  static const Color orange = Color(0xFFFF6A00);
  static const Color white = Colors.white;
  static const Color grey = Color(0xFF9E9E9E);
  static const Color border = Color(0xFF292929);

  late final TextEditingController
      controller;

  final GlobalKey<FormState> _formKey =
      GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();

    controller =
        TextEditingController(
      text:
          widget.initialStock.toString(),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final stock = int.parse(
      controller.text.trim(),
    );

    Navigator.of(context).pop(stock);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: cardBlack,
      title: const Text(
        'Update Stock',
        style:
            TextStyle(
          color: white,
          fontWeight:
              FontWeight.w900,
        ),
      ),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: controller,
          autofocus: true,
          keyboardType:
              TextInputType.number,
          style:
              const TextStyle(
            color: white,
            fontSize: 14,
          ),
          cursorColor: orange,
          decoration:
              InputDecoration(
            labelText:
                'Stock Quantity',
            hintText:
                'Enter quantity',
            prefixIcon:
                const Icon(
              Icons.inventory_2_outlined,
              color: orange,
            ),
            labelStyle:
                const TextStyle(
              color: grey,
            ),
            hintStyle:
                const TextStyle(
              color: Colors.white30,
            ),
            filled: true,
            fillColor: black,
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
                width: 1.4,
              ),
            ),
            errorStyle:
                const TextStyle(
              color: Colors.redAccent,
              fontSize: 10,
            ),
          ),
          validator: (value) {
            final stock =
                int.tryParse(
              value?.trim() ?? '',
            );

            if (stock == null ||
                stock < 0) {
              return 'Enter a valid quantity';
            }

            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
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
        ElevatedButton(
          onPressed: _submit,
          style:
              ElevatedButton.styleFrom(
            backgroundColor: orange,
            foregroundColor: black,
            elevation: 0,
          ),
          child: const Text(
            'UPDATE',
            style:
                TextStyle(
              fontWeight:
                  FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}