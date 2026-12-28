import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: String.fromEnvironment('API_KEY'),
      appId: String.fromEnvironment('APP_ID'),
      messagingSenderId: String.fromEnvironment('SENDER_ID'),
      projectId: String.fromEnvironment('PROJECT_ID'),
    ),
  );
  runApp(const Galaxy());
}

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
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) =>
            snapshot.data == null ? const LoginPage() : const HomePage(),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  String error = '';

  Future<void> enter(bool register) async {
    setState(() => error = '');
    try {
      final auth = FirebaseAuth.instance;
      final mail = email.text.trim().toLowerCase();
      if (register) {
        await auth.createUserWithEmailAndPassword(
            email: mail, password: password.text);
      } else {
        await auth.signInWithEmailAndPassword(
            email: mail, password: password.text);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = 'Ошибка: ${e.code}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('✦ Galaxy')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Почта'),
          ),
          TextField(
            controller: password,
            obscureText: true,
            decoration: const InputDecoration(
                labelText: 'Пароль (от 6 символов)'),
          ),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: () => enter(false), child: const Text('Войти')),
          TextButton(
              onPressed: () => enter(true),
              child: const Text('Зарегистрироваться')),
          Text(error),
        ],
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final me = FirebaseAuth.instance.currentUser!.email!;
  late final chats = FirebaseFirestore.instance
      .collection('chats')
      .where('members', arrayContains: me)
      .snapshots();

  void addChat() {
    var other = '';
    showDialog(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Новый чат'),
        content: TextField(
          keyboardType: TextInputType.emailAddress,
          decoration:
              const InputDecoration(hintText: 'Почта собеседника'),
          onChanged: (v) => other = v,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialog);
              final mail = other.trim().toLowerCase();
              if (mail.contains('@') && mail != me) {
                final members = [me, mail]..sort();
                FirebaseFirestore.instance
                    .collection('chats')
                    .doc(members.join('_'))
                    .set({'members': members});
              }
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
      appBar: AppBar(
        title: Text(me),
        actions: [
          IconButton(
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: addChat,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder(
        stream: chats,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text('${snapshot.error}');
          final docs = snapshot.data?.docs ?? [];
          return ListView(
            children: [
              for (final doc in docs)
                ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(List<String>.from(doc['members'])
                      .firstWhere((m) => m != me, orElse: () => me)),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ChatPage(id: doc.id)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.id});

  final String id;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final me = FirebaseAuth.instance.currentUser!.email!;
  final controller = TextEditingController();
  late final messages = FirebaseFirestore.instance
      .collection('chats')
      .doc(widget.id)
      .collection('messages');
  late final stream =
      messages.orderBy('createdAt', descending: true).snapshots();

  void send() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    messages.add({
      'text': text,
      'from': me,
      'createdAt': FieldValue.serverTimestamp(),
    });
    controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Чат')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder(
                stream: stream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) return Text('${snapshot.error}');
                  final docs = snapshot.data?.docs ?? [];
                  return ListView(
                    reverse: true,
                    padding: const EdgeInsets.all(12),
                    children: [
                      for (final doc in docs)
                        Align(
                          alignment: doc['from'] == me
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Text(doc['text']),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      decoration:
                          const InputDecoration(hintText: 'Сообщение'),
                      onSubmitted: (_) => send(),
                    ),
                  ),
                  IconButton(
                      onPressed: send, icon: const Icon(Icons.send)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}



