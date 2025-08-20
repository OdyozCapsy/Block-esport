import 'package:flutter/material.dart';

class Hud extends StatelessWidget {
  final int chain;
  final int speedMs;

  const Hud({
    super.key,
    required this.chain,
    required this.speedMs,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 6, // évite les overflows sur petits écrans
      children: [
        _chip('Chaîne', '${chain}x', context),
        _chip('Chute', '${speedMs}ms', context),
      ],
    );
  }

  Widget _chip(String label, String value, BuildContext ctx) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF151A21),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: Theme.of(ctx).textTheme.bodyMedium),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
