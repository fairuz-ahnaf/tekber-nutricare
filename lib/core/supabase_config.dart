import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';

// Nilai --dart-define mengalahkan .env (docs/TASKS/DB-LOCAL.md).
Future<void> initSupabase() async {
  await dotenv.load(fileName: '.env');

  // Mode memory tidak butuh koneksi Supabase sama sekali.
  if (!AppConfig.useSupabase) return;

  final url = AppConfig.supabaseUrlDefine.isNotEmpty
      ? AppConfig.supabaseUrlDefine
      : dotenv.env['SUPABASE_URL']!;
  final key = AppConfig.supabaseKeyDefine.isNotEmpty
      ? AppConfig.supabaseKeyDefine
      : dotenv.env['SUPABASE_PUBLISHABLE_KEY']!;

  await Supabase.initialize(url: url, publishableKey: key);

  // Belum ada layar auth: mode supabase login otomatis sebagai akun demo.
  // Kredensial demo hanya dipakai bila URL menunjuk Supabase lokal.
  if (AppConfig.isLocalSupabase(url) &&
      Supabase.instance.client.auth.currentSession == null) {
    await Supabase.instance.client.auth.signInWithPassword(
      email: 'raka@demo.local',
      password: 'demo-nutricare-123',
    );
  }
}

SupabaseClient get supabase => Supabase.instance.client;
