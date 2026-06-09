import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart'; // 👈 Hive import
import 'utils/theme.dart';
import 'screens/home_screen.dart';

void main() async {
  // Ensure Flutter framework binding is ready
  WidgetsFlutterBinding.ensureInitialized();
  
  // ✅ Hive Initialize karein local storage ke liye
  await Hive.initFlutter();
  
  // ✅ History save karne ke liye ek box open karein
  await Hive.openBox('scan_history');

  runApp(const TradeAnalyzerApp());
}

class TradeAnalyzerApp extends StatelessWidget {
  const TradeAnalyzerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QUANT RADAR',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const HomeScreen(),
    );
  }
}