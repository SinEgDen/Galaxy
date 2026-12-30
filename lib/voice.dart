import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart';

class VoiceButton extends StatefulWidget {
  const VoiceButton({super.key, required this.onSend});
  final void Function(String data, int seconds) onSend;

  @override
  State<VoiceButton> createState() => _VoiceButtonState();
}

class _VoiceButtonState extends State<VoiceButton> {
  final recorder = AudioRecorder();
  Timer? timer;
  int seconds = 0;
  bool recording = false;
  bool busy = false;

  Future<void> start() async {
    if (!await recorder.hasPermission() || !mounted) return;
    await recorder.start(
      const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 32000,
          sampleRate: 22050,
          numChannels: 1),
      path: '${Directory.systemTemp.path}/voice.m4a',
    );
    if (!mounted) return;
    setState(() {
      recording = true;
      seconds = 0;
    });
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => seconds++);
      if (seconds >= 120) toggle();
    });
  }

  Future<void> stop(bool send) async {
    timer?.cancel();
    final length = seconds;
    final path = await recorder.stop();
    if (mounted) setState(() => recording = false);
    if (!send || path == null || length < 1) return;
    final data = base64Encode(await File(path).readAsBytes());
    if (data.length < 900000) widget.onSend(data, length);
  }

  Future<void> toggle([bool send = true]) async {
    if (busy) return;
    busy = true;
    try {
      recording ? await stop(send) : await start();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Микрофон: $e')));
      }
    }
    busy = false;
  }

  @override
  void dispose() {
    timer?.cancel();
    recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () {
        if (recording) toggle(false);
      },
      child: TextButton.icon(
        onPressed: toggle,
        icon: Icon(recording ? Icons.stop_circle : Icons.mic,
            color: recording ? Colors.red : null),
        label: Text(recording ? '$seconds с' : ''),
      ),
    );
  }
}

class VoiceBubble extends StatefulWidget {
  const VoiceBubble({super.key, required this.data, required this.seconds});
  final String data;
  final int seconds;

  @override
  State<VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<VoiceBubble> {
  final player = AudioPlayer();
  late final StreamSubscription done;
  bool playing = false;

  @override
  void initState() {
    super.initState();
    done = player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => playing = false);
    });
  }

  Future<void> toggle() async {
    setState(() => playing = !playing);
    if (playing) {
      await player.play(BytesSource(base64Decode(widget.data)));
    } else {
      await player.stop();
    }
  }

  @override
  void dispose() {
    done.cancel();
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.seconds;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
            onPressed: toggle,
            color: Colors.white,
            icon: Icon(playing ? Icons.stop : Icons.play_arrow)),
        const Icon(Icons.graphic_eq, color: Colors.white70),
        const SizedBox(width: 8),
        Text('${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}',
            style: const TextStyle(color: Colors.white)),
      ],
    );
  }
}
