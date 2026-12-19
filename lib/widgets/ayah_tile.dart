import 'package:flutter/material.dart';

import '../models/ayah.dart';

class AyahTile extends StatelessWidget {
  final Ayah ayah;
  final bool isPlaying;
  final VoidCallback onPlay;

  const AyahTile({
    super.key,
    required this.ayah,
    required this.isPlaying,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // AnimatedContainer smoothly fades the highlight color in and out
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isPlaying ? colors.primaryContainer : colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ayah.text,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 22, height: 1.8),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                onPressed: onPlay,
                icon: Icon(
                  isPlaying ? Icons.stop_circle : Icons.play_circle,
                  size: 32,
                  color: colors.primary,
                ),
              ),
              const Spacer(),
              CircleAvatar(
                radius: 14,
                child: Text(
                  '${ayah.numberInSurah}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}