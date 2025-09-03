// screens/main_menu_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/adventure_provider.dart';
import 'adventure_graph_screen.dart';
import 'save_load_screen.dart';

class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdventureProvider>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Adventure Editor')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () {
                provider.newGame();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdventureGraphScreen(),
                  ),
                );
              },
              child: const Text('New Adventure'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const SaveLoadScreen(isSaveMode: false),
                  ),
                );
              },
              child: const Text('Load Adventure'),
            ),
          ],
        ),
      ),
    );
  }
}
