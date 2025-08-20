import 'package:flutter/material.dart';

class ControlsBar extends StatelessWidget {
  final VoidCallback onLeft;
  final VoidCallback onRight;
  final VoidCallback onRotateCW;
  final VoidCallback onRotateCCW;
  final VoidCallback onSoftDrop;

  const ControlsBar({
    super.key,
    required this.onLeft,
    required this.onRight,
    required this.onRotateCW,
    required this.onRotateCCW,
    required this.onSoftDrop,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      alignment: WrapAlignment.center,
      children: [
        FilledButton.tonal(
          onPressed: onLeft,
          child: const Icon(Icons.keyboard_arrow_left),
        ),
        FilledButton.tonal(
          onPressed: onRotateCCW,
          child: const Icon(Icons.rotate_left),
        ),
        FilledButton.tonal(
          onPressed: onRotateCW,
          child: const Icon(Icons.rotate_right),
        ),
        FilledButton.tonal(
          onPressed: onRight,
          child: const Icon(Icons.keyboard_arrow_right),
        ),
        FilledButton(
          onPressed: onSoftDrop,
          child: const Icon(Icons.arrow_downward),
        ),
      ],
    );
  }
}
