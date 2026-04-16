import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: SpeechPage(),
    );
  }
}

class SpeechPage extends StatefulWidget {
  const SpeechPage({super.key});

  @override
  State<SpeechPage> createState() => _SpeechPageState();
}

class _SpeechPageState extends State<SpeechPage> {
  final recorder = AudioRecorder();

  bool isRecording = false;
  bool isLoading = false;

  String transcript = '';
  String summary = '';
  String? filePath;

  Future<void> toggleRecording() async {
    if (isRecording) {
      setState(() {
        isRecording = false;
        isLoading = true;
      });

      final path = await recorder.stop();

      if (path != null) {
        await uploadAudio(path);
      }

      setState(() {
        isLoading = false;
      });

      return;
    }

    if (await recorder.hasPermission()) {
      final dir = await getApplicationDocumentsDirectory();
      filePath = "${dir.path}/recording.m4a";

      await recorder.start(
        const RecordConfig(),
        path: filePath!,
      );

      setState(() {
        isRecording = true;
      });
    }
  }

  Future<void> uploadAudio(String path) async {
    final uri = Uri.parse("http://127.0.0.1:8000/process-audio");

    final request = http.MultipartRequest("POST", uri);
    request.files.add(await http.MultipartFile.fromPath("file", path));

    final response = await request.send();
    final res = await http.Response.fromStream(response);

    final data = jsonDecode(res.body);

    setState(() {
      transcript = data["transcript"] ?? "";
      summary = data["summary"] ?? "";
    });
  }

  @override
  void dispose() {
    recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Dentix Speech AI")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton.icon(
              onPressed: isLoading ? null : toggleRecording,
              icon: Icon(isRecording ? Icons.stop : Icons.mic),
              label: Text(isRecording ? "Stop" : "Start Recording"),
            ),
            const SizedBox(height: 10),

            if (isRecording)
              const Text("🔴 Recording..."),

            if (isLoading)
              const CircularProgressIndicator(),

            const SizedBox(height: 20),

            const Text("Transcript", style: TextStyle(fontWeight: FontWeight.bold)),
            Expanded(child: SingleChildScrollView(child: Text(transcript))),

            const Text("Summary", style: TextStyle(fontWeight: FontWeight.bold)),
            Expanded(child: SingleChildScrollView(child: Text(summary))),
          ],
        ),
      ),
    );
  }
}