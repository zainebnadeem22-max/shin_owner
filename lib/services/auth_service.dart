import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService._();

  static final AuthService instance =
      AuthService._();

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // CURRENT USER
  // ============================================================

  User? get currentUser =>
      _supabase.auth.currentUser;

  // ============================================================
  // IS LOGGED IN
  // ============================================================

  bool get isLoggedIn =>
      _supabase.auth.currentUser != null;

  // ============================================================
  // CHECK OWNER ACCESS
  // ============================================================

  Future<bool> isOwner() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      return false;
    }

    try {
      final response = await _supabase
          .from('owner_users')
          .select('user_id')
          .eq('user_id', user.id)
          .maybeSingle();

      return response != null;
    } catch (_) {
      return false;
    }
  }

  // ============================================================
  // OWNER LOGIN
  // ============================================================

  Future<User> ownerLogin({
    required String email,
    required String password,
  }) async {
    final response =
        await _supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    final user = response.user;

    if (user == null) {
      throw Exception('Login failed.');
    }

    // ----------------------------------------------------------
    // VERY IMPORTANT:
    // Auth account alone is NOT enough for owner access.
    // User must also exist in owner_users.
    // ----------------------------------------------------------

    final owner = await _supabase
        .from('owner_users')
        .select('user_id')
        .eq('user_id', user.id)
        .maybeSingle();

    if (owner == null) {
      await _supabase.auth.signOut();

      throw Exception(
        'This account is not authorized to access the SHIN Owner Panel.',
      );
    }

    return user;
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> logout() async {
    await _supabase.auth.signOut();
  }

  // ============================================================
  // GET OWNER DATA
  // ============================================================

  Future<Map<String, dynamic>?> getOwnerData() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      return null;
    }

    final response = await _supabase
        .from('owner_users')
        .select()
        .eq('user_id', user.id)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    return Map<String, dynamic>.from(
      response,
    );
  }

  // ============================================================
  // CHECK OWNER SESSION
  // ============================================================

  Future<bool> hasValidOwnerSession() async {
    if (!isLoggedIn) {
      return false;
    }

    return await isOwner();
  }

  // ============================================================
  // GET OWNER USER ID
  // ============================================================

  String? get ownerUserId =>
      _supabase.auth.currentUser?.id;
}

