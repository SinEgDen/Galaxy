import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'call.dart';
import 'voice.dart';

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
const panel = Color(0xFF231B45);

String myEmail() => FirebaseAuth.instance.currentUser!.email!;

String chatName(Map<String, dynamic> chat) {
  if (chat['group'] == true) return chat['title'] ?? 'Группа';
  final me = myEmail();
  final nick = (chat['nick'] as Map?)?[me];
  if (nick != null && nick != '') return nick;
  return (chat['members'] as List)
      .firstWhere((m) => m != me, orElse: () => me);
}

String clock(dynamic stamp) {
  if (stamp is! Timestamp) return '';
  final d = stamp.toDate();
  return '${d.hour}:${d.minute.toString().padLeft(2, '0')}';
}

Widget avatar(String name, bool group) {
  final color = HSLColor.fromAHSL(
          1, (name.hashCode % 360).toDouble(), 0.55, 0.5)
      .toColor();
  return CircleAvatar(
    radius: 24,
    backgroundColor: color,
    foregroundColor: Colors.white,
    child: group
        ? const Icon(Icons.group)
        : Text(name.isEmpty ? '?' : name.characters.first.toUpperCase()),
  );
}

Future<String?> ask(BuildContext context, String title, String hint,
    [String start = '']) {
  var value = start;
  return showDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: start,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onChanged: (v) => value = v,
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Отмена')),
        FilledButton(
            onPressed: () => Navigator.pop(dialog, value.trim()),
            child: const Text('Готово')),
      ],
    ),
  );
}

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
        appBarTheme: const AppBarTheme(backgroundColor: Color(0x66000000)),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none),
        ),
      ),
      builder: (context, child) => Space(child: child!),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) => snapshot.data == null
            ? const LoginPage()
            : const CallListener(child: HomePage()),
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
    final paint = Paint()..color = Colors.white.withAlpha(90);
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
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(28),
          children: [
            const SizedBox(height: 40),
            const Icon(Icons.auto_awesome, size: 100, color: violet),
            const Text('Galaxy',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold)),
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
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final me = myEmail();
  final db = FirebaseFirestore.instance.collection('chats');
  late final chats = db.where('members', arrayContains: me).snapshots();

  void open(String id) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => ChatPage(id: id)));
  }

  Future<void> addChat() async {
    final text = await ask(context, 'Новый чат', 'Почта собеседника');
    final mail = (text ?? '').toLowerCase();
    if (!mail.contains('@') || mail == me) return;
    final members = [me, mail]..sort();
    final id = members.join('_');
    db.doc(id).set({'members': members}, SetOptions(merge: true));
    if (mounted) open(id);
  }

  Future<void> addGroup() async {
    final title = await ask(context, 'Новая группа', 'Название');
    if (title == null || title.isEmpty || !mounted) return;
    final text = await ask(context, 'Участники', 'Почты через пробел');
    if (text == null) return;
    final mails = text
        .toLowerCase()
        .split(RegExp(r'[\s,;]+'))
        .where((m) => m.contains('@'));
    final members = {me, ...mails}.toList();
    if (members.length < 2) return;
    final doc = db.doc();
    doc.set({'members': members, 'group': true, 'title': title});
    if (mounted) open(doc.id);
  }

  void menu() {
    showModalBottomSheet(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_add),
              title: const Text('Новый чат'),
              onTap: () {
                Navigator.pop(sheet);
                addChat();
              },
            ),
            ListTile(
              leading: const Icon(Icons.group_add),
              title: const Text('Новая группа'),
              onTap: () {
                Navigator.pop(sheet);
                addGroup();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Galaxy'),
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
        onPressed: menu,
        child: const Icon(Icons.edit),
      ),
      body: StreamBuilder(
        stream: chats,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text('${snapshot.error}');
          final docs = [...?snapshot.data?.docs];
          if (docs.isEmpty) {
            return const Center(child: Text('Нажмите ✎, чтобы начать чат'));
          }
          int when(Map<String, dynamic> c) =>
              (c['time'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
          docs.sort((a, b) => when(b.data()).compareTo(when(a.data())));
          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 1, indent: 76),
            itemBuilder: (context, i) {
              final chat = docs[i].data();
              final name = chatName(chat);
              return ListTile(
                leading: avatar(name, chat['group'] == true),
                title: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(chat['last'] ?? 'Нет сообщений',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Text(clock(chat['time'])),
                onTap: () => open(docs[i].id),
              );
            },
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
  final me = myEmail();
  final controller = TextEditingController();
  final photos = <String, MemoryImage>{};
  late final chat =
      FirebaseFirestore.instance.collection('chats').doc(widget.id);
  late final info = chat.snapshots();
  late final stream = chat
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots();

  void toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> post(Map<String, dynamic> data, String preview) async {
    try {
      await chat.collection('messages').add({
        ...data,
        'from': me,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await chat.update(
          {'last': preview, 'time': FieldValue.serverTimestamp()});
    } catch (e) {
      toast('Не отправилось: $e');
    }
  }

  void send() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    controller.clear();
    post({'text': text}, text);
  }

  Future<void> sendPhoto(ImageSource source) async {
    final file = await ImagePicker().pickImage(
        source: source, maxWidth: 1000, maxHeight: 1000, imageQuality: 60);
    if (file == null) return;
    final data = base64Encode(await file.readAsBytes());
    if (data.length > 900000) {
      toast('Фото слишком большое');
      return;
    }
    post({'text': '', 'image': data}, '📷 Фото');
  }

  Future<void> rename(Map<String, dynamic> data) async {
    final group = data['group'] == true;
    final name = await ask(
        context,
        group ? 'Название группы' : 'Имя собеседника',
        'Имя',
        chatName(data));
    if (name == null) return;
    if (group) {
      if (name.isNotEmpty) chat.update({'title': name});
    } else {
      chat.set({
        'nick': {me: name}
      }, SetOptions(merge: true));
    }
  }

  Widget bubble(String id, Map<String, dynamic> m, bool group) {
    final mine = m['from'] == me;
    final String? data = m['image'];
    final String? audio = m['audio'];
    final image = data == null
        ? null
        : photos.putIfAbsent(id, () => MemoryImage(base64Decode(data)));
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        constraints: const BoxConstraints(maxWidth: 290),
        decoration: BoxDecoration(
          color: mine ? violet : panel,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (group && !mine)
              Text('${m['from']}'.split('@').first,
                  style: const TextStyle(color: Color(0xFFE0A0FF))),
            if (audio != null)
              VoiceBubble(
                  key: ValueKey(id), data: audio, seconds: m['seconds'] ?? 0)
            else if (image != null)
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      backgroundColor: Colors.black,
                      appBar: AppBar(),
                      body: Center(
                          child:
                              InteractiveViewer(child: Image(image: image))),
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image(
                      image: image,
                      width: 260,
                      height: 260,
                      fit: BoxFit.cover,
                      gaplessPlayback: true),
                ),
              )
            else
              Text(m['text'] ?? '',
                  style: const TextStyle(color: Colors.white, fontSize: 16)),
            Text(clock(m['createdAt']),
                style: const TextStyle(color: Colors.white54, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: info,
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final group = data?['group'] == true;
        final name = data == null ? '' : chatName(data);
        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(children: [
              avatar(name, group),
              const SizedBox(width: 10),
              Expanded(child: Text(name, overflow: TextOverflow.ellipsis)),
            ]),
            actions: [
              if (data != null && !group)
                IconButton(
                    onPressed: () => startCall(
                        context,
                        (data['members'] as List)
                            .firstWhere((m) => m != me, orElse: () => me),
                        name),
                    icon: const Icon(Icons.call)),
              if (data != null)
                IconButton(
                    onPressed: () => rename(data),
                    icon: const Icon(Icons.edit)),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: StreamBuilder(
                    stream: stream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return Text('${snapshot.error}');
                      final docs = snapshot.data?.docs ?? [];
                      return ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.all(12),
                        itemCount: docs.length,
                        itemBuilder: (context, i) =>
                            bubble(docs[i].id, docs[i].data(), group),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      IconButton(
                          onPressed: () => sendPhoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo)),
                      IconButton(
                          onPressed: () => sendPhoto(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera)),
                      Expanded(
                        child: TextField(
                          controller: controller,
                          minLines: 1,
                          maxLines: 4,
                          decoration:
                              const InputDecoration(hintText: 'Сообщение'),
                        ),
                      ),
                      VoiceButton(
                        onSend: (audio, seconds) => post(
                            {'text': '', 'audio': audio, 'seconds': seconds},
                            '🎤 Голосовое'),
                      ),
                      IconButton.filled(
                          onPressed: send, icon: const Icon(Icons.send)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
