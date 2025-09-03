// main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/adventure_provider.dart';
import 'screens/main_menu_screen.dart';
import 'screens/adventure_graph_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AdventureProvider(),
      child: MaterialApp(
        title: 'Adventure Graph Editor',
        theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
        home: const MainMenuScreen(),
        routes: {
          '/main': (context) => const MainMenuScreen(),
          '/editor': (context) => const AdventureGraphScreen(),
        },
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
