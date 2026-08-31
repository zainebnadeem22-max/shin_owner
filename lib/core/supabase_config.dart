import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  SupabaseConfig._();

  static const String supabaseUrl =
      'https://wqxvmaqlvdogninyfilp.supabase.co';

  static const String supabaseAnonKey =
      'sb_publishable_MqfeaoByChAYXFwunY9wnw_vQ-Qoh4Q';

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }

  static SupabaseClient get client {
    return Supabase.instance.client;
  }
}