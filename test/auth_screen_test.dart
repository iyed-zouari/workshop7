// test/auth_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../lib/auth_service.dart';
import '../lib/screens/auth_screen.dart';

@GenerateMocks([AuthService])
void main() {
  late MockAuthService mockAuthService;

  setUp(() {
    mockAuthService = MockAuthService();
  });

  Widget createTestWidget(Widget child) {
    return MaterialApp(
      home: ChangeNotifierProvider<AuthService>.value(
        value: mockAuthService,
        child: child,
      ),
    );
  }

  group('AuthScreen', () {
    testWidgets('should display sign in form by default', (WidgetTester tester) async {
      when(mockAuthService.isAuthenticated).thenReturn(false);

      await tester.pumpWidget(createTestWidget(const AuthScreen()));

      expect(find.text('Connexion'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Mot de passe'), findsOneWidget);
      expect(find.text('Se connecter'), findsOneWidget);
    });

    testWidgets('should switch to sign up form when toggle is pressed', (WidgetTester tester) async {
      when(mockAuthService.isAuthenticated).thenReturn(false);

      await tester.pumpWidget(createTestWidget(const AuthScreen()));

      expect(find.text('Connexion'), findsOneWidget);

      // Tap the toggle button
      await tester.tap(find.text('Pas encore de compte ? S\'inscrire'));
      await tester.pumpAndSettle();

      expect(find.text('Créer un compte'), findsOneWidget);
      expect(find.text('Nom d\'utilisateur'), findsOneWidget);
      expect(find.text('Créer un compte'), findsWidgets);
    });

    testWidgets('should validate email field', (WidgetTester tester) async {
      when(mockAuthService.isAuthenticated).thenReturn(false);

      await tester.pumpWidget(createTestWidget(const AuthScreen()));

      // Try to submit without email
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();

      expect(find.text('Veuillez entrer un email'), findsOneWidget);
    });

    testWidgets('should validate password field', (WidgetTester tester) async {
      when(mockAuthService.isAuthenticated).thenReturn(false);

      await tester.pumpWidget(createTestWidget(const AuthScreen()));

      // Enter email but not password
      await tester.enterText(find.byType(TextFormField).first, 'test@example.com');
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();

      expect(find.text('Veuillez entrer un mot de passe'), findsOneWidget);
    });

    testWidgets('should call signIn when form is valid', (WidgetTester tester) async {
      when(mockAuthService.isAuthenticated).thenReturn(false);
      when(mockAuthService.signIn(any, any)).thenAnswer((_) async {});

      await tester.pumpWidget(createTestWidget(const AuthScreen()));

      // Enter valid credentials
      final emailField = find.byType(TextFormField).first;
      final passwordField = find.byType(TextFormField).last;

      await tester.enterText(emailField, 'test@example.com');
      await tester.enterText(passwordField, 'password123');
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();

      verify(mockAuthService.signIn('test@example.com', 'password123')).called(1);
    });

    testWidgets('should call signUp when in sign up mode and form is valid', (WidgetTester tester) async {
      when(mockAuthService.isAuthenticated).thenReturn(false);
      when(mockAuthService.signUp(
        email: anyNamed('email'),
        password: anyNamed('password'),
        username: anyNamed('username'),
      )).thenAnswer((_) async {});

      await tester.pumpWidget(createTestWidget(const AuthScreen()));

      // Switch to sign up
      await tester.tap(find.text('Pas encore de compte ? S\'inscrire'));
      await tester.pumpAndSettle();

      // Enter valid credentials
      final usernameField = find.byType(TextFormField).first;
      final emailField = find.byType(TextFormField).at(1);
      final passwordField = find.byType(TextFormField).last;

      await tester.enterText(usernameField, 'testuser');
      await tester.enterText(emailField, 'test@example.com');
      await tester.enterText(passwordField, 'password123');
      await tester.tap(find.text('Créer un compte'));
      await tester.pumpAndSettle();

      verify(mockAuthService.signUp(
        email: 'test@example.com',
        password: 'password123',
        username: 'testuser',
      )).called(1);
    });

    testWidgets('should validate username length in sign up', (WidgetTester tester) async {
      when(mockAuthService.isAuthenticated).thenReturn(false);

      await tester.pumpWidget(createTestWidget(const AuthScreen()));

      // Switch to sign up
      await tester.tap(find.text('Pas encore de compte ? S\'inscrire'));
      await tester.pumpAndSettle();

      // Enter short username
      await tester.enterText(find.byType(TextFormField).first, 'ab');
      await tester.tap(find.text('Créer un compte'));
      await tester.pumpAndSettle();

      expect(find.text('Le nom d\'utilisateur doit contenir au moins 3 caractères'), findsOneWidget);
    });

    testWidgets('should display error message when sign in fails', (WidgetTester tester) async {
      when(mockAuthService.isAuthenticated).thenReturn(false);
      when(mockAuthService.signIn(any, any)).thenThrow(Exception('Invalid login credentials'));

      await tester.pumpWidget(createTestWidget(const AuthScreen()));

      // Enter credentials and submit
      final emailField = find.byType(TextFormField).first;
      final passwordField = find.byType(TextFormField).last;

      await tester.enterText(emailField, 'test@example.com');
      await tester.enterText(passwordField, 'wrongpassword');
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Invalid login credentials'), findsOneWidget);
    });
  });
}

