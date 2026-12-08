import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService._internal();
  static final AuthService instance = AuthService._internal();

  final SupabaseClient _client = Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;
  bool get isLoggedIn => currentUser != null;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<void> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    debugPrint('🔐 [AuthService] signUp START: email=$email');
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'display_name': displayName ?? email.split('@').first},
      );
      debugPrint('✅ [AuthService] signUp SUCCESS');
      debugPrint('   User ID: ${response.user?.id}');
      debugPrint('   Session: ${response.session != null}');
      debugPrint('   User after: ${currentUser?.email}');
    } catch (e, stack) {
      debugPrint('❌ [AuthService] signUp ERROR: $e');
      debugPrint('   Stack: $stack');
      rethrow;
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    debugPrint('🔐 [AuthService] signIn START: email=$email');
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      debugPrint('✅ [AuthService] signIn SUCCESS');
      debugPrint('   User ID: ${response.user?.id}');
    } catch (e, stack) {
      debugPrint('❌ [AuthService] signIn ERROR: $e');
      debugPrint('   Stack: $stack');
      rethrow;
    }
  }

  Future<void> signOut() async {
    debugPrint('🔐 [AuthService] signOut');
    await _client.auth.signOut();
  }

  Future<String?> loadDisplayName() async {
    final uid = currentUser?.id;
    if (uid == null) return null;
    final row = await _client
        .from('profiles')
        .select('display_name')
        .eq('id', uid)
        .maybeSingle();
    return row?['display_name'] as String?;
  }

  Future<void> updateDisplayName(String name) async {
    final uid = currentUser?.id;
    if (uid == null) return;
    await _client.from('profiles').update({'display_name': name}).eq('id', uid);
  }
}