import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi Tienda'), centerTitle: true),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(onPressed: () {}, child: const Text('ADMINISTRAR')),

            const SizedBox(height: 20),

            ElevatedButton(onPressed: () {}, child: const Text('VER CATÁLOGO')),
          ],
        ),
      ),
    );
  }
}
