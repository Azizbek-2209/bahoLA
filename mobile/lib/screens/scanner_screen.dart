import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/app_models.dart';
import '../scanner/local_omr_scanner.dart';
import '../scanner/scanner_overlay.dart';
import '../services/auth_service.dart';
import '../services/ocr_service.dart';
import '../services/result_evaluator.dart';
import '../widgets/app_shell.dart';
import 'result_screen.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, this.embed = false});

  static const route = '/scanner';
  final bool embed;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final _localScanner = LocalOmrScanner();
  final _ocr = OcrService();
  CameraController? _controller;
  List<Exam> _exams = [];
  Exam? _selectedExam;
  bool _cameraReady = false;
  bool _processing = false;
  bool _liveMode = false;
  bool _loaded = false;
  int? _initialExamId;
  Timer? _liveTimer;
  String? _status;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is Exam) {
      _initialExamId = argument.id;
    }
    _loaded = true;
    _load();
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    _controller?.dispose();
    _ocr.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final session = context.read<AppSession>();
    final exams = await session.api.exams();
    if (!mounted) return;
    setState(() {
      _exams = exams;
      _selectedExam = exams.isEmpty
          ? null
          : exams.firstWhere(
              (exam) => exam.id == _initialExamId,
              orElse: () => exams.first,
            );
    });
    await _initCamera();
  }

  Future<void> _initCamera() async {
    final permission = await Permission.camera.request();
    if (!permission.isGranted) {
      setState(() => _status = 'Camera permission is required');
      return;
    }
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      setState(() => _status = 'No camera found');
      return;
    }
    final controller = CameraController(cameras.first, ResolutionPreset.high,
        enableAudio: false);
    await controller.initialize();
    if (!mounted) return;
    setState(() {
      _controller = controller;
      _cameraReady = true;
      _status = 'Align the sheet inside the border';
    });
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: DropdownButtonFormField<Exam>(
            initialValue: _selectedExam,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Exam'),
            items: [
              for (final exam in _exams)
                DropdownMenuItem(
                    value: exam,
                    child: Text('${exam.title} (${exam.totalQuestions})')),
            ],
            onChanged: (exam) => setState(() => _selectedExam = exam),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_controller?.value.isInitialized ?? false)
                    CameraPreview(_controller!)
                  else
                    Container(
                      color: Colors.black,
                      alignment: Alignment.center,
                      child: Text(_status ?? 'Starting camera',
                          style: const TextStyle(color: Colors.white)),
                    ),
                  ScannerOverlay(ready: _cameraReady && !_processing),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 18,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .52),
                          borderRadius: BorderRadius.circular(8)),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          _processing
                              ? 'Grading sheet...'
                              : (_status ?? 'Ready'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _processing ? null : _pickImage,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Import'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _cameraReady && !_processing ? _toggleLive : null,
                  icon: Icon(_liveMode
                      ? Icons.stop_circle_outlined
                      : Icons.play_circle_outline),
                  label: Text(_liveMode ? 'Stop live' : 'Live scan'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _processing || !_cameraReady ? null : _capture,
                  icon: _processing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.camera_alt_outlined),
                  label: const Text('Scan'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (widget.embed) return content;
    return AppShell(title: 'Scan Sheet', child: content);
  }

  Future<void> _capture() async {
    if (_controller == null || _selectedExam == null) return;
    setState(() => _processing = true);
    try {
      final file = await _controller!.takePicture();
      await _grade(File(file.path));
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  void _toggleLive() {
    if (_liveMode) {
      _stopLive();
      return;
    }
    setState(() {
      _liveMode = true;
      _status = 'Live grading: hold the sheet steady inside the frame';
    });
    _liveTimer?.cancel();
    _liveTimer = Timer.periodic(const Duration(seconds: 3), (_) => _liveTick());
    _liveTick();
  }

  void _stopLive() {
    _liveTimer?.cancel();
    _liveTimer = null;
    if (mounted) {
      setState(() {
        _liveMode = false;
        _status = 'Align the sheet inside the border';
      });
    }
  }

  Future<void> _liveTick() async {
    if (!_liveMode ||
        _processing ||
        _controller == null ||
        _selectedExam == null) {
      return;
    }
    try {
      setState(() {
        _processing = true;
        _status = 'Live grading...';
      });
      final file = await _controller!.takePicture();
      final accepted = await _grade(File(file.path), auto: true);
      if (accepted) _stopLive();
    } catch (_) {
      if (mounted) {
        setState(() => _status = 'Searching for a readable sheet...');
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    final path = result?.files.single.path;
    if (path == null) return;
    setState(() => _processing = true);
    try {
      await _grade(File(path));
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<bool> _grade(File image, {bool auto = false}) async {
    final exam = _selectedExam;
    if (exam == null) return false;
    final session = context.read<AppSession>();
    try {
      await _ocr.readText(image);
    } catch (_) {}
    try {
      final result = await session.api
          .scanSheet(examId: exam.id, image: image, deviceId: session.deviceId);
      if (auto && result.confidence < .45) {
        if (mounted) {
          setState(() => _status =
              'Keep steady: low confidence ${(result.confidence * 100).round()}%');
        }
        return false;
      }
      if (mounted) {
        Navigator.of(context).pushNamed(ResultScreen.route, arguments: result);
      }
      return true;
    } catch (_) {
      final local = await _localScanner.scan(
        image,
        totalQuestions: exam.totalQuestions,
        optionsCount: exam.optionsCount,
        sheetMode: exam.sheetMode,
        numericDigits: exam.numericDigits,
      );
      final evaluated = evaluateLocalAnswers(
        exam,
        local.answers,
        confidence: local.confidence,
        offline: true,
        recommendationFallback: 'Sync this scan to update class analytics.',
      );
      if (auto && evaluated.confidence < .45) {
        if (mounted) {
          setState(() => _status =
              'Keep steady: low confidence ${(evaluated.confidence * 100).round()}%');
        }
        return false;
      }
      final offlineId = const Uuid().v4();
      final payload = {
        'offline_scan_id': offlineId,
        'exam_id': exam.id,
        'student_id': null,
        'roll_number': null,
        'detected_answers': local.answers,
        'confidence': local.confidence,
        'device_id': session.deviceId,
        'created_at': DateTime.now().toIso8601String(),
      };
      await session.offlineStore.saveScan(
          id: offlineId,
          examId: exam.id,
          payload: payload,
          imagePath: image.path);
      await session.refreshPendingScans();
      if (mounted) {
        Navigator.of(context)
            .pushNamed(ResultScreen.route, arguments: evaluated);
      }
      return true;
    }
  }
}
