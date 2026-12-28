import 'dart:math';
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

const violet = Color(0xFF7C4DFF);
const pink = Color(0xFFE040FB);

class Galaxy extends StatelessWidget {
  const Galaxy({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Galaxy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: violet,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent, centerTitle: true),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none),
        ),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) =>
            snapshot.data == null ? const LoginPage() : const HomePage(),
      ),
    );
  }
}

class Space extends StatelessWidget {
  const Space({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B0620), Color(0xFF1E0F4A), Color(0xFF080414)],
        ),
      ),
      child: CustomPaint(painter: Stars(), child: child),
    );
  }
}

class Stars extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(7);
    final paint = Paint()..color = Colors.white.withAlpha(110);
    for (var i = 0; i < 90; i++) {
      canvas.drawCircle(
        Offset(random.nextDouble() * size.width,
            random.nextDouble() * size.height),
        random.nextDouble() * 1.6,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter old) => false;
}

class Spiral extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint();
    for (var arm = 0; arm < 3; arm++) {
      for (var i = 0; i < 70; i++) {
        final t = i / 70;
        final a = arm * 2 * pi / 3 + t * 4.2;
        paint.color = Color.lerp(Colors.white, pink, t)!;
        canvas.drawCircle(
          center + Offset(cos(a), sin(a)) * (t * size.width / 2),
          4 * (1 - t) + 1,
          paint,
        );
      }
    }
    canvas.drawCircle(center, 9, paint..color = const Color(0xFFFFF0DC));
  }

  @override
  bool shouldRepaint(CustomPainter old) => false;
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
    setState(() => error = 'Подождите...');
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
      if (mounted) setState(() => error = 'Ошибка: ${e.code} ${e.message}');
    } catch (e) {
      if (mounted) setState(() => error = 'Ошибка: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Space(
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(28),
            children: [
              const SizedBox(height: 30),
              Center(
                child: CustomPaint(
                    size: const Size(160, 160), painter: Spiral()),
              ),
              const SizedBox(height: 16),
              const Text('Galaxy',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(fontSize: 40, fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    hintText: 'Почта', prefixIcon: Icon(Icons.mail)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(
                    hintText: 'Пароль (от 6 символов)',
                    prefixIcon: Icon(Icons.lock)),
              ),
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: violet,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52)),
                onPressed: () => enter(false),
                child: const Text('Войти'),
              ),
              TextButton(
                  onPressed: () => enter(true),
                  child: const Text('Зарегистрироваться')),
              SelectableText(error, textAlign: TextAlign.center),
            ],
          ),
        ),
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
    return Space(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('✦ Galaxy'),
          actions: [
            IconButton(
              onPressed: () => FirebaseAuth.instance.signOut(),
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: violet,
          foregroundColor: Colors.white,
          onPressed: addChat,
          child: const Icon(Icons.add),
        ),
        body: StreamBuilder(
          stream: chats,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text('${snapshot.error}');
            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return const Center(child: Text('Нажмите +, чтобы начать чат'));
            }
            return ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final doc in docs) tile(doc.id, List.from(doc['members'])),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget tile(String id, List members) {
    final String name =
        members.firstWhere((m) => m != me, orElse: () => me);
    return Card(
      color: Colors.white.withAlpha(20),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: violet,
          foregroundColor: Colors.white,
          child: Text(name[0].toUpperCase()),
        ),
        title: Text(name),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ChatPage(id: id, name: name)),
        ),
      ),
    );
  }
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.id, required this.name});

  final String id;
  final String name;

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

  Widget bubble(String text, bool mine) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: mine
                ? const [violet, Color(0xFFAA00FF)]
                : const [Color(0xFF2A2250), Color(0xFF2A2250)],
          ),
        ),
        child: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Space(
      child: Scaffold(
        appBar: AppBar(title: Text(widget.name)),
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
                          bubble(doc['text'], doc['from'] == me),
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
                    const SizedBox(width: 8),
                    IconButton.filled(
                        onPressed: send, icon: const Icon(Icons.send)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
