import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'connectivity_service.dart';
import 'geo_service.dart';
import 'queue_provider.dart';
import 'auth_service.dart';
import 'screens/auth_screen.dart';
import 'screens/agent_room_manager_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'room_list_screen.dart';

// TODO: Replace with your Supabase URL and anon key
const supabaseUrl = "https://gfsatlxmhyvdxyfvffas.supabase.co";
const supabaseAnonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imdmc2F0bHhtaHl2ZHh5ZnZmZmFzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjM1NzExMzksImV4cCI6MjA3OTE0NzEzOX0.Kjr7NE9EpikkvIQrkB8ukXzN7LQNag6RFMXvnOT26-M";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Auth Service - manages authentication and user profile
        ChangeNotifierProvider(create: (_) => AuthService()),
        // Connectivity Service - monitors network status
        ChangeNotifierProvider(
          create: (_) => ConnectivityService(),
        ),
        // Geo Service - handles location
        Provider(
          create: (_) => GeoService(),
        ),
        // Queue Provider - manages waiting room data
        ChangeNotifierProxyProvider<ConnectivityService, QueueProvider>(
          create: (context) => QueueProvider(
            supabase: Supabase.instance.client,
            geoService: context.read<GeoService>(),
            connectivityService: context.read<ConnectivityService>(),
          ),
          update: (context, connectivityService, queueProvider) =>
              queueProvider ??
              QueueProvider(
                supabase: Supabase.instance.client,
                geoService: context.read<GeoService>(),
                connectivityService: connectivityService,
              ),
        ),
      ],
      child: MaterialApp(
        title: 'Secure Waiting Room',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        home: const AuthGate(), // Central auth gate
      ),
    );
  }
}

/// Central authentication gate that routes users based on their role
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();

    if (!authService.isAuthenticated) {
      return const AuthScreen();
    }

    // Wait for profile to load before routing
    if (authService.userProfile == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Route based on role
    if (authService.isAdmin) {
      return const AdminDashboardScreen();
    } else if (authService.isAgent) {
      return const AgentRoomManagerScreen();
    } else {
      return const RoomListScreen(); // Clients see public rooms
    }
  }
}
