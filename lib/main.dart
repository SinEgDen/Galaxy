import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
    final paint = Paint()..color = Colors.white.withAlpha(90);
    for (var i = 0; i
