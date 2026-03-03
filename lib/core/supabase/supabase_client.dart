import 'package:supabase_flutter/supabase_flutter.dart';

/// Global Supabase client accessor
final supabase = Supabase.instance.client;

/// Current authenticated user ID — throws if not logged in
String get currentUserId {
  final userId = supabase.auth.currentUser?.id;
  if (userId == null) throw Exception('User not authenticated');
  return userId;
}

/// Returns true if user is currently authenticated
bool get isAuthenticated => supabase.auth.currentUser != null;