import 'package:flutter/material.dart';

import '../services/quran_api_service.dart';

class ErrorView extends StatelessWidget {
  final ApiErrorType type;
  final String message;
  final VoidCallback onRetry;
  final String buttonLabel;

  const ErrorView({
    super.key,
    required this.type,
    required this.message,
    required this.onRetry,
    this.buttonLabel = 'Retry',
  });

  IconData get _icon => switch (type) {
        ApiErrorType.offline => Icons.wifi_off,
        ApiErrorType.timeout => Icons.timer_off,
        ApiErrorType.empty => Icons.search_off,
        ApiErrorType.server => Icons.cloud_off,
      };

  @override
  Widget build(BuildContext context) {
    return Center(
      // Scroll view prevents overflow on small screens
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}