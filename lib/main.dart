import 'package:flutter/material.dart';
import 'services/firebase_service.dart';
import 'screens/lobby_screen.dart';
import 'screens/game_screen.dart'; // 👈 importe ton écran de jeu

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.init(); // init + auth anonyme
  runApp(const FallingPairsApp());
}

class FallingPairsApp extends StatelessWidget {
  const FallingPairsApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Falling Pairs',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      initialRoute: "/", // 👈 point d’entrée
      routes: {
        "/": (context) => const LobbyScreen(),
        "/game": (context) => const GameScreen(), // 👈 enregistré ici
      },
    );
  }
}
