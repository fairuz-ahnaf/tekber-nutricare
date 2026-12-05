// Konfigurasi sumber data & Supabase lewat --dart-define.
// Define ini mengalahkan isi .env (lihat docs/TASKS/DB-LOCAL.md).
abstract final class AppConfig {
  static const String dataSource = String.fromEnvironment(
    'DATA_SOURCE',
    defaultValue: 'memory',
  );

  static const String supabaseUrlDefine = String.fromEnvironment(
    'SUPABASE_URL',
  );

  static const String supabaseKeyDefine = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static bool get useSupabase => dataSource == 'supabase';

  // Kredensial demo hanya boleh dipakai ke Supabase lokal (Docker).
  static bool isLocalSupabase(String url) =>
      url.contains('127.0.0.1') ||
      url.contains('localhost') ||
      url.contains('10.0.2.2');
}
