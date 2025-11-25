// test/auth_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../lib/auth_service.dart';

@GenerateMocks([SupabaseClient, GoTrueClient, User])
void main() {
  group('Profile', () {
    test('should create profile from map', () {
      final map = {
        'id': 'test-id',
        'username': 'testuser',
        'role': 'client',
        'waiting_room_id': null,
      };

      final profile = Profile.fromMap(map);

      expect(profile.id, 'test-id');
      expect(profile.username, 'testuser');
      expect(profile.role, 'client');
      expect(profile.waitingRoomId, null);
    });

    test('should default to client role if not provided', () {
      final map = {
        'id': 'test-id',
        'username': 'testuser',
      };

      final profile = Profile.fromMap(map);

      expect(profile.role, 'client');
    });

    test('should identify admin role correctly', () {
      final profile = Profile(
        id: 'test-id',
        username: 'admin',
        role: 'admin',
      );

      expect(profile.isAdmin, true);
      expect(profile.isAgent, false);
      expect(profile.isClient, false);
    });

    test('should identify agent role correctly', () {
      final profile = Profile(
        id: 'test-id',
        username: 'agent',
        role: 'agent',
        waitingRoomId: 'room-123',
      );

      expect(profile.isAdmin, false);
      expect(profile.isAgent, true);
      expect(profile.isClient, false);
    });

    test('should identify client role correctly', () {
      final profile = Profile(
        id: 'test-id',
        username: 'client',
        role: 'client',
      );

      expect(profile.isAdmin, false);
      expect(profile.isAgent, false);
      expect(profile.isClient, true);
    });
  });
}

