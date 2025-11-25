// lib/auth_service.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Profile {
  final String id;
  final String username;
  final String role;
  final String? waitingRoomId;

  const Profile({
    required this.id,
    required this.username,
    required this.role,
    this.waitingRoomId,
  });

  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      id: map['id'] as String,
      username: map['username'] ?? map['id'],
      role: map['role'] ?? 'client',
      waitingRoomId: map['waiting_room_id'] as String?,
    );
  }

  bool get isAdmin => role == 'admin';
  bool get isAgent => role == 'agent';
  bool get isClient => role == 'client';
}

class AuthService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  User? _currentUser;
  Profile? _userProfile;

  User? get currentUser => _currentUser;
  Profile? get userProfile => _userProfile;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _userProfile?.isAdmin ?? false;
  bool get isAgent => _userProfile?.isAgent ?? false;

  AuthService() {
    // Listen to global auth state changes
    _supabase.auth.onAuthStateChange.listen((data) async {
      final event = data.event;
      _currentUser = data.session?.user;
      if (event == AuthChangeEvent.signedIn || event == AuthChangeEvent.initialSession) {
        await _loadUserProfile();
      } else if (event == AuthChangeEvent.signedOut) {
        _userProfile = null;
      }
      notifyListeners();
    });
  }

  Future<void> _loadUserProfile() async {
    if (_currentUser == null) return;

    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('id', _currentUser!.id)
          .single();

      _userProfile = Profile.fromMap(data);
      notifyListeners(); // In case profile loads after initial auth event
    } catch (e) {
      // Handle missing profile (e.g., trigger failed)
      debugPrint('Failed to load profile: $e');
      // Optionally: create profile manually or show error
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String username,
  }) async {
    await _supabase.auth.signUp(
      email: email,
      password: password,
      data: {'username': username}, // Sent to trigger via raw_user_meta_data

    );
  }

  Future<void> signIn(String email, String password) async {
    await _supabase.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }
}

