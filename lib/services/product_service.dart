
import 'package:supabase_flutter/supabase_flutter.dart';

class ProductService {
  ProductService._();

  static final ProductService instance =
      ProductService._();

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // GET ALL PRODUCTS
  // ============================================================

  Future<List<Map<String, dynamic>>> getProducts() async {
    final response = await _supabase
        .from('products')
        .select()
        .order(
          'created_at',
          ascending: false,
        );

    return List<Map<String, dynamic>>.from(
      response,
    );
  }

  // ============================================================
  // GET AVAILABLE PRODUCTS
  // ============================================================

  Future<List<Map<String, dynamic>>>
      getAvailableProducts() async {
    final response = await _supabase
        .from('products')
        .select()
        .eq('is_available', true)
        .order(
          'created_at',
          ascending: false,
        );

    return List<Map<String, dynamic>>.from(
      response,
    );
  }

  // ============================================================
  // GET SINGLE PRODUCT
  // ============================================================

  Future<Map<String, dynamic>?> getProductById(
    dynamic productId,
  ) async {
    final response = await _supabase
        .from('products')
        .select()
        .eq('id', productId)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    return Map<String, dynamic>.from(
      response,
    );
  }

  // ============================================================
  // ADD PRODUCT
  // ============================================================

  Future<Map<String, dynamic>> addProduct({
    required String name,
    required String description,
    required String category,
    required double price,
    required String imageUrl,
    bool isAvailable = true,
  }) async {
    final response = await _supabase
        .from('products')
        .insert({
          'name': name.trim(),
          'description': description.trim(),
          'category': category.trim(),
          'price': price,
          'image_url': imageUrl.trim(),
          'is_available': isAvailable,
        })
        .select()
        .single();

    return Map<String, dynamic>.from(
      response,
    );
  }

  // ============================================================
  // UPDATE PRODUCT
  // ============================================================

  Future<Map<String, dynamic>> updateProduct({
    required dynamic productId,
    required String name,
    required String description,
    required String category,
    required double price,
    required String imageUrl,
    required bool isAvailable,
  }) async {
    final response = await _supabase
        .from('products')
        .update({
          'name': name.trim(),
          'description': description.trim(),
          'category': category.trim(),
          'price': price,
          'image_url': imageUrl.trim(),
          'is_available': isAvailable,
        })
        .eq('id', productId)
        .select()
        .single();

    return Map<String, dynamic>.from(
      response,
    );
  }

  // ============================================================
  // UPDATE AVAILABILITY ONLY
  // ============================================================

  Future<void> updateAvailability({
    required dynamic productId,
    required bool isAvailable,
  }) async {
    await _supabase
        .from('products')
        .update({
          'is_available': isAvailable,
        })
        .eq('id', productId);
  }

  // ============================================================
  // DELETE PRODUCT
  // ============================================================

  Future<void> deleteProduct(
    dynamic productId,
  ) async {
    await _supabase
        .from('products')
        .delete()
        .eq('id', productId);
  }

  // ============================================================
  // GET CATEGORIES
  // ============================================================

  Future<List<String>> getCategories() async {
    final products = await getProducts();

    final categories = products
        .map(
          (product) =>
              product['category']?.toString().trim() ?? '',
        )
        .where(
          (category) => category.isNotEmpty,
        )
        .toSet()
        .toList();

    categories.sort();

    return categories;
  }

  // ============================================================
  // SEARCH PRODUCTS
  // ============================================================

  Future<List<Map<String, dynamic>>> searchProducts(
    String query,
  ) async {
    final search = query.trim();

    if (search.isEmpty) {
      return getProducts();
    }

    final response = await _supabase
        .from('products')
        .select()
        .or(
          'name.ilike.%$search%,'
          'description.ilike.%$search%,'
          'category.ilike.%$search%',
        )
        .order(
          'created_at',
          ascending: false,
        );

    return List<Map<String, dynamic>>.from(
      response,
    );
  }
}

