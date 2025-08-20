import 'package:flutter/material.dart';

class GameOverDialog extends StatelessWidget {
  final bool victory;
  const GameOverDialog({super.key, required this.victory});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(victory ? "Victoire 🎉" : "Défaite 💀"),
      content: Text(victory
          ? "Ton adversaire est K.O. !"
          : "Tu as perdu cette manche."),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop(); // ferme le dialog
            Navigator.of(context).pop(); // retour lobby
          },
          child: const Text("Quitter"),
        ),
      ],
    );
  }
}
