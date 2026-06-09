import 'package:flutter/material.dart';
import '../utils/theme.dart';

class TimeframeScreen extends StatelessWidget {
  const TimeframeScreen({super.key});

  final List<String> timeframes = const ['1m', '5m', '15m', '1h', '4h', '1D', '1W'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Timeframe')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, // Ek row mein 3 dibbe
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2, // Width aur height ka ratio
        ),
        itemCount: timeframes.length,
        itemBuilder: (context, index) {
          return InkWell(
            onTap: () => Navigator.pop(context, timeframes[index]),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.neonBlue.withOpacity(0.2)),
              ),
              alignment: Alignment.center,
              child: Text(
                timeframes[index],
                style: const TextStyle(
                  fontSize: 16, 
                  fontWeight: FontWeight.bold, 
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}