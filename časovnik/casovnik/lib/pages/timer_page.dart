import 'dart:async';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../models/timer_entry.dart';
import '../services/storage.dart';

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  final _clientController = TextEditingController();
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _ticker;
  int _displaySeconds = 0;

  // voice
  late stt.SpeechToText _speech;
  bool _listening = false;
  String _lastWords = '';

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
  }

  @override
  void dispose() {
    _clientController.dispose();
    _ticker?.cancel();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _displaySeconds = _stopwatch.elapsed.inSeconds;
      });
    });
  }

  void _start() {
    if (!_stopwatch.isRunning) {
      _stopwatch.start();
      _startTicker();
      setState(() {});
    }
  }

  void _pause() {
    if (_stopwatch.isRunning) {
      _stopwatch.stop();
      setState(() {});
    }
  }

  void _reset() {
    _stopwatch.reset();
    _displaySeconds = 0;
    setState(() {});
  }

  Future<void> _stopAndSave() async {
    final seconds = _stopwatch.elapsed.inSeconds;
    _stopwatch.stop();
    _ticker?.cancel();
    if (seconds > 0) {
      final entry = TimerEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        client: _clientController.text.trim().isEmpty ? 'Brez imena' : _clientController.text.trim(),
        seconds: seconds,
        date: DateTime.now(),
      );
      await StorageService.addTimer(entry);
    }
    setState(() {});
  }

  String _format(int secs) {
    final h = secs ~/ 3600;
    final m = (secs % 3600) ~/ 60;
    final s = secs % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _toggleListening() async {
    if (!_listening) {
      final available = await _speech.initialize(onStatus: (s) {}, onError: (e) {});
      if (!available) return;
      setState(() => _listening = true);
      _speech.listen(onResult: (r) {
        setState(() {
          _lastWords = r.recognizedWords.toLowerCase();
        });
        _processVoice(_lastWords);
      }, localeId: 'sl_SI');
    } else {
      _speech.stop();
      setState(() => _listening = false);
    }
  }

  void _processVoice(String words) {
    if (words.contains('začni') || words.contains('start')) {
      _start();
    } else if (words.contains('pauza') || words.contains('pause')) {
      _pause();
    } else if (words.contains('ustavi') || words.contains('stop')) {
      _stopAndSave();
    } else if (words.contains('ponastavi') || words.contains('reset')) {
      _reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRunning = _stopwatch.isRunning;
    final isStopped = !_stopwatch.isRunning && _stopwatch.elapsed.inSeconds > 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Tajmer')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _clientController,
              decoration: const InputDecoration(labelText: 'Za koga (ime)') ,
            ),
            const SizedBox(height: 24),
            Center(child: Text(_format(_displaySeconds), style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold))),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: isRunning ? null : _start,
                  child: const Text('Začni'),
                ),
                ElevatedButton(
                  onPressed: isRunning ? _pause : null,
                  child: const Text('Pauza'),
                ),
                ElevatedButton(
                  onPressed: isStopped ? _start : null,
                  child: const Text('Nadaljuj'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: _reset,
                  child: const Text('Ponastavi'),
                ),
                ElevatedButton(
                  onPressed: _stopAndSave,
                  child: const Text('Ustavi in shrani'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  icon: Icon(_listening ? Icons.mic : Icons.mic_none),
                  onPressed: _toggleListening,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(_listening ? 'Poslušam: $_lastWords' : 'Govorna kontrola: pritisni mikrofon')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
