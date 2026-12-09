import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/models/profile.dart';

class AuthRepository {
  final SupabaseClient _client = Supabase.instance.client;

  Future<Profile?> login(String email, String password) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    if (response.user != null) {
      return await getCurrentProfile();
    }
    return null;
  }

  Future<Profile?> getCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final data = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (data != null) return Profile.fromJson(data);
    return null;
  }

  Future<void> logout() async {
    await _client.auth.signOut();
  }
}