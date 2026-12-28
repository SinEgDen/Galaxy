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
      home: const HomePage(),
    );
  }
}

final Map<String, List<String>> messages = {};

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final chats = ['Семья', 'Друзья', 'Игры'];

  void addChat() {
    var name = '';
    showDialog(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Новый чат'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Имя'),
          onChanged: (v) => name = v,
        ),
        actions: [
          TextButton(
            onPressed: () {
              final title = name.trim();
              if (title.isNotEmpty && !chats.contains(title)) {
                setState(() => chats.add(title));
              }
              Navigator.pop(dialog);
            },
            child: const Text('Создать'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('✦ Galaxy')),
      floatingActionButton: FloatingActionButton(
        onPressed: addChat,
        child: const Icon(Icons.add),
      ),
      body: ListView(
        children: [
          for (final name in chats)
            ListTile(
              leading: CircleAvatar(child: Text(name.characters.first)),
              title: Text(name),
              subtitle: const Text('Открыть чат'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ChatPage(name: name)),
              ),
            ),
        ],
      ),
    );
  }
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.name});

  final String name;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final controller = TextEditingController();

  void send() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      messages.putIfAbsent(widget.name, () => []).add(text);
    });
    controller.clear();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = messages[widget.name] ?? [];
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  for (final text in list)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text(text),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      decoration: const InputDecoration(hintText: 'Сообщение'),
                      onSubmitted: (_) => send(),
                    ),
                  ),
                  IconButton(onPressed: send, icon: const Icon(Icons.send)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}



