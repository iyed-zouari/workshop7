// lib/screens/agent_room_manager_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../queue_provider.dart';
import '../auth_service.dart';
import '../waiting_room_screen.dart';

/// Screen for agents to manage their assigned waiting room
class AgentRoomManagerScreen extends StatefulWidget {
  const AgentRoomManagerScreen({super.key});

  @override
  State<AgentRoomManagerScreen> createState() => _AgentRoomManagerScreenState();
}

class _AgentRoomManagerScreenState extends State<AgentRoomManagerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<QueueProvider>().fetchWaitingRooms();
    });
  }

  Future<void> _callNextClient(String roomId) async {
    final queueProvider = context.read<QueueProvider>();
    await queueProvider.fetchClientsForRoom(roomId, limit: 1);
    
    final clients = queueProvider.clients;
    if (clients.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aucun client dans la file d\'attente')),
        );
      }
      return;
    }

    final firstClient = clients.first;
    final clientId = firstClient['id']?.toString();
    final clientName = firstClient['name']?.toString() ?? 'Client';

    if (clientId != null) {
      await queueProvider.removeClient(clientId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$clientName appelé et retiré de la file')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final userProfile = authService.userProfile;
    final roomId = userProfile?.waitingRoomId;

    if (roomId == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Gestionnaire de Salle'),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.warning, size: 64, color: Colors.orange),
              SizedBox(height: 16),
              Text(
                'Aucune salle assignée',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'Contactez un administrateur pour vous assigner une salle',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestionnaire de Salle'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authService.signOut();
            },
            tooltip: 'Déconnexion',
          ),
        ],
      ),
      body: Consumer<QueueProvider>(
        builder: (context, queueProvider, _) {
          // Find the assigned room
          final rooms = queueProvider.rooms;
          final assignedRoom = rooms.firstWhere(
            (room) => room['id']?.toString() == roomId,
            orElse: () => <String, dynamic>{},
          );

          if (assignedRoom.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final roomName = assignedRoom['name']?.toString() ?? 'Salle inconnue';

          return Column(
            children: [
              // Room info card
              Card(
                margin: const EdgeInsets.all(16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.meeting_room,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            roomName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Agent: ${userProfile?.username ?? "Inconnu"}',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ),
              // Action buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => WaitingRoomScreen(
                                roomId: roomId,
                                roomName: roomName,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.visibility),
                        label: const Text('Voir la file'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _callNextClient(roomId),
                        icon: const Icon(Icons.call),
                        label: const Text('Appeler suivant'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Quick stats or client list preview
              Expanded(
                child: WaitingRoomScreen(
                  roomId: roomId,
                  roomName: roomName,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

