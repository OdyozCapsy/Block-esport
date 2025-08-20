import 'package:flutter/material.dart';
import '../services/ws_service.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final ws = WsService.instance;
  final nameCtrl = TextEditingController(text: "Player");
  final codeCtrl = TextEditingController();

  String? roomCode;
  List<Map<String, dynamic>> players = [];

  @override
  void initState() {
    super.initState();
    if (!ws.connected) ws.connect();

    ws.onMessage = (msg) {
      switch (msg["type"]) {
        case "welcome":
          setState(() {}); // myId dispo si besoin
          break;

        case "room_created":
          setState(() => roomCode = (msg["roomCode"] ?? msg["code"]) as String?);
          break;

        case "joined_room":
        // ✅ confirmation ciblée au joueur 2
          setState(() {
            roomCode = (msg["roomCode"] as String?) ?? roomCode ?? codeCtrl.text.trim().toUpperCase();
            players = List<Map<String, dynamic>>.from(msg["players"] as List);
          });
          break;

        case "room_update":
        // ✅ refresh liste joueurs pour tous
          final list = List<Map<String, dynamic>>.from(msg["players"] as List);
          // Si l'écran du joiner n'a pas encore roomCode, on l’infère
          roomCode ??= codeCtrl.text.trim().toUpperCase();
          setState(() => players = list);
          break;

        case "game_start":
          Navigator.of(context).pushReplacementNamed(
            "/game",
            arguments: {
              "seed": msg["seed"],
              "players": msg["players"],
              "me": ws.myId,
            },
          );
          break;

        case "error":
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text((msg["message"] ?? "Erreur").toString())),
          );
          break;
      }
    };
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    codeCtrl.dispose();
    super.dispose();
  }

  void _create() {
    ws.send({"type": "create_room", "name": nameCtrl.text.trim()});
  }

  void _join() {
    ws.send({
      "type": "join_room",
      "roomCode": codeCtrl.text.trim().toUpperCase(),
      "name": nameCtrl.text.trim(),
    });
  }

  void _start() {
    ws.send({"type": "start_game"});
  }

  @override
  Widget build(BuildContext context) {
    final canStart = players.length >= 2 && roomCode != null;

    return Scaffold(
      appBar: AppBar(title: const Text("Lobby")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: "Votre pseudo"),
            ),
            const SizedBox(height: 12),

            if (roomCode == null) ...[
              ElevatedButton(onPressed: _create, child: const Text("Créer une room")),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: codeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: "Code room"),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(onPressed: _join, child: const Text("Rejoindre")),
                ],
              ),
            ] else ...[
              Text("Code room : $roomCode", style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              const Text("Joueurs :"),
              ...players.map((p) => ListTile(
                leading: const Icon(Icons.person),
                title: Text((p["name"] ?? "Player").toString()),
                subtitle: Text("id ${p["id"]}"),
              )),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: canStart ? _start : null,
                child: const Text("Démarrer la partie"),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
