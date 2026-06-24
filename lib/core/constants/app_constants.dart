/// App-wide constants
/// ⚠️  Remplacer SUPABASE_URL et SUPABASE_ANON_KEY par vos valeurs réelles
///    (Supabase Dashboard > Settings > API)
class AppConstants {
  // ── Supabase ────────────────────────────────────────────────
  static const String supabaseUrl = 'https://tmrsxaoxetjhkjeeellq.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InRtcnN4YW94ZXRqaGtqZWVlbGxxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODEwNjcyNzQsImV4cCI6MjA5NjY0MzI3NH0.6-YXinCK31f-gWjO9qHB1V9fPhBswNEwScydCaQekoY';

  // ── SharedPreferences keys ──────────────────────────────────
  static const String prefPlayerName = 'player_name';
  static const String prefPlayerId   = 'player_id';

  // ── Leaderboard ─────────────────────────────────────────────
  static const int leaderboardPageSize = 50;

  // ── Game ────────────────────────────────────────────────────
  static const int roomCodeLength = 6;
}
