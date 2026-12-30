import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

final calls = FirebaseFirestore.instance.collection('calls');
bool inCall = false;

void startCall(BuildContext context, String peer, String title) {
  if (inCall) return;
  inCall = true;
  Navigator.push(context,
      MaterialPageRoute(builder: (_) => CallPage(peer: peer, title: title)));
}

class CallListener extends StatefulWidget {
  const CallListener({super.key, required this.child});
  final Widget child;

  @override
  State<CallListener> createState() => _CallListenerState();
}

class _CallListenerState extends State<CallListener> {
  StreamSubscription? sub;

  @override
  void initState() {
    super.initState();
    final me = FirebaseAuth.instance.currentUser!.email!;
    sub = calls.where('to', isEqualTo: me).snapshots().listen((snapshot) {
      for (final change in snapshot.docChanges) {
        final data = change.doc.data();
        final time = data?['createdAt'];
        if (inCall ||
            change.type != DocumentChangeType.added ||
            data?['status'] != 'ringing' ||
            time is! Timestamp ||
            DateTime.now().difference(time.toDate()).inSeconds.abs() > 90) {
          continue;
        }
        inCall = true;
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => CallPage(
                  peer: data!['from'],
                  title: data['from'],
                  incoming: change.doc)),
        );
      }
    });
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class CallPage extends StatefulWidget {
  const CallPage(
      {super.key, required this.peer, required this.title, this.incoming});
  final String peer;
  final String title;
  final DocumentSnapshot<Map<String, dynamic>>? incoming;

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  late final doc = widget.incoming?.reference ?? calls.doc();
  RTCPeerConnection? pc;
  MediaStream? mic;
  StreamSubscription? sub;
  Timer? timeout;
  Timer? buzz;
  late String status;
  bool waiting = false;
  bool muted = false;
  bool speaker = false;
  bool answered = false;
  bool closed = false;

  @override
  void initState() {
    super.initState();
    waiting = widget.incoming != null;
    status = waiting ? 'Входящий звонок' : 'Вызов...';
    if (waiting) {
      watch();
      buzz = Timer.periodic(
          const Duration(seconds: 1), (_) => HapticFeedback.vibrate());
    } else {
      connect();
    }
    timeout = Timer(const Duration(seconds: 45), () {
      if (!answered) close();
    });
  }

  void watch() {
    sub = doc.snapshots().listen((snapshot) async {
      final data = snapshot.data();
      if (data == null) return;
      if (data['status'] == 'ended') {
        close();
      } else if (widget.incoming == null &&
          data['answer'] != null &&
          !answered) {
        answered = true;
        await pc?.setRemoteDescription(
            RTCSessionDescription(data['answer'], 'answer'));
      }
    });
  }

  Future<void> connect() async {
    try {
      mic = await navigator.mediaDevices
          .getUserMedia({'audio': true, 'video': false});
      if (!mounted) return release();
      pc = await createPeerConnection({
        'iceServers': [
          {'urls': 'stun:stun.l.google.com:19302'}
        ],
        'sdpSemantics': 'unified-plan',
      });
      if (!mounted) return release();
      for (final track in mic!.getAudioTracks()) {
        await pc!.addTrack(track, mic!);
      }
      final gathered = Completer<void>();
      pc!.onIceGatheringState = (state) {
        if (state == RTCIceGatheringState.RTCIceGatheringStateComplete &&
            !gathered.isCompleted) {
          gathered.complete();
        }
      };
      pc!.onConnectionState = (state) {
        if (!mounted) return;
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          setState(() => status = 'Разговор');
        } else if (state ==
            RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
          setState(() => status = 'Не удалось соединиться');
        }
      };
      final incoming = widget.incoming;
      if (incoming != null) {
        await pc!.setRemoteDescription(
            RTCSessionDescription(incoming.data()!['offer'], 'offer'));
      }
      final local = incoming == null
          ? await pc!.createOffer()
          : await pc!.createAnswer();
      await pc!.setLocalDescription(local);
      await gathered.future
          .timeout(const Duration(seconds: 4), onTimeout: () {});
      if (!mounted) return;
      final sdp = (await pc!.getLocalDescription())!.sdp;
      if (incoming == null) {
        await doc.set({
          'from': FirebaseAuth.instance.currentUser!.email,
          'to': widget.peer,
          'offer': sdp,
          'status': 'ringing',
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (!mounted) {
          await doc.update({'status': 'ended'});
          return;
        }
        watch();
      } else {
        await doc.update({'answer': sdp, 'status': 'active'});
      }
    } catch (e) {
      if (mounted) setState(() => status = 'Ошибка: $e');
    }
  }

  void accept() {
    buzz?.cancel();
    answered = true;
    setState(() {
      waiting = false;
      status = 'Соединение...';
    });
    connect();
  }

  void close() {
    if (closed || !mounted) return;
    closed = true;
    Navigator.pop(context);
  }

  void release() {
    mic?.getTracks().forEach((t) => t.stop());
    mic?.dispose();
    pc?.close();
    mic = null;
    pc = null;
  }

  @override
  void dispose() {
    inCall = false;
    timeout?.cancel();
    buzz?.cancel();
    sub?.cancel();
    doc.update({'status': 'ended'}).catchError((_) {});
    release();
    super.dispose();
  }

  Widget round(IconData icon, Color color, VoidCallback onTap) {
    return IconButton.filled(
      iconSize: 34,
      padding: const EdgeInsets.all(18),
      style: IconButton.styleFrom(
          backgroundColor: color, foregroundColor: Colors.white),
      onPressed: onTap,
      icon: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120A30),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            const Icon(Icons.account_circle, size: 120),
            Text(widget.title, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 8),
            Text(status, textAlign: TextAlign.center),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                if (waiting)
                  round(Icons.call, Colors.green, accept)
                else ...[
                  round(muted ? Icons.mic_off : Icons.mic, Colors.white24, () {
                    setState(() => muted = !muted);
                    mic?.getAudioTracks().forEach((t) => t.enabled = !muted);
                  }),
                  round(speaker ? Icons.volume_up : Icons.hearing,
                      Colors.white24, () {
                    setState(() => speaker = !speaker);
                    Helper.setSpeakerphoneOn(speaker);
                  }),
                ],
                round(Icons.call_end, Colors.red, close),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
