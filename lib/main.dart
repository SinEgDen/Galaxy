import 'package:flutter/material.dart';

void main() => runApp(const Galaxy());

class Galaxy extends StatelessWidget {
  const Galaxy({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Galaxy',
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        brightness: Brightness.dark,
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('✦ Galaxy')),
        body: ListView(
          children: [
            for (final name in ['Семья', 'Друзья', 'Игры'])
              ListTile(
                leading: CircleAvatar(child: Text(name[0])),
                title: Text(name),
                subtitle: const Text('Пока нет сообщений'),
              ),
          ],
        ),
      ),
    );
  }
}
