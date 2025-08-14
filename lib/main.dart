import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'screens/home_screen.dart'; // ← 既に作ったやつを呼ぶ

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '一坪の海岸線グルメ会割り勘計算機',
      theme: ThemeData(useMaterial3: true),
      home: const HomeScreen(), // ← ここが超重要（テンプレのカウンターじゃない）
    );
  }
}
