import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

import '../../core/face_recognition_service.dart';
import '../staff/staff_model.dart';
import '../staff/staff_store.dart';
import 'attendance_model.dart';
import 'attendance_store.dart';

import '../shifts/shift_store.dart';
import '../shifts/shift_attendance_service.dart';

class FaceCameraScreen extends StatefulWidget {
  const FaceCameraScreen({super.key});

  @override
  State<FaceCameraScreen> createState() => _FaceCameraScreenState();
}

class _FaceCameraScreenState extends State<FaceCameraScreen> {
  final FaceRecognitionService _recognitionService = FaceRecognitionService();
  final FlutterTts _flutterTts = FlutterTts();

  late final FaceDetector _faceDetector;

  CameraController? _cameraController;
  CameraDescription? _selectedCamera;

  bool _cameraReady = false;
  bool _modelReady = false;
  bool _ttsReady = false;
  bool _isTakingPicture = false;

  String? _cameraError;
  String? _modelError;

  String _systemStatus = 'Initializing...';
  String _attendanceMode = 'Entry';

  StaffModel? _matchedStaff;
  double? _bestDistance;

  @override
  void initState() {
    super.initState();

    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.accurate,
        enableClassification: true,
        minFaceSize: 0.15,
      ),
    );

    _initializeAll();
    _initTts();
    _enableKioskMode();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _faceDetector.close();
    _flutterTts.stop();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _initializeAll() async {
    await _loadModel();
    await _initializeCamera();
  }

  Future<void> _loadModel() async {
    try {
      await _recognitionService.loadModel();

      if (!mounted) return;
      setState(() {
        _modelReady = true;
        _modelError = null;
        _systemStatus = 'Model ready';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _modelReady = false;
        _modelError = e.toString();
        _systemStatus = 'Model load failed';
      });
    }
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('No camera available');
      }

      final frontCameras = cameras.where(
        (camera) => camera.lensDirection == CameraLensDirection.front,
      );

      _selectedCamera =
          frontCameras.isNotEmpty ? frontCameras.first : cameras.first;

      final controller = CameraController(
        _selectedCamera!,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();

      if (!mounted) return;
      setState(() {
        _cameraController = controller;
        _cameraReady = true;
        _cameraError = null;
        _systemStatus = 'Camera ready';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraReady = false;
        _cameraError = e.toString();
        _systemStatus = 'Camera failed';
      });
    }
  }

  Future<void> _initTts() async {
    try {
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.45);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      if (!mounted) return;
      setState(() {
        _ttsReady = true;
      });
    } catch (_) {}
  }

  Future<void> _speak(String text) async {
    if (!_ttsReady) return;

    try {
      await _flutterTts.stop();
      await _flutterTts.speak(text);
    } catch (_) {}
  }

  Future<void> _enableKioskMode() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  List<AttendanceModel> _getTodayStaffRecords(String staffId) {
    final now = DateTime.now();
    return AttendanceStore.attendanceRecords.where((record) {
      return record.staffId == staffId && _isSameDay(record.dateTime, now);
    }).toList();
  }

  Future<bool> _checkLivenessFromCapturedImage(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final faces = await _faceDetector.processImage(inputImage);

    if (faces.isEmpty) {
      throw Exception('No face detected');
    }

    final face = faces.first;
    final leftEye = face.leftEyeOpenProbability;
    final rightEye = face.rightEyeOpenProbability;

    if (leftEye == null || rightEye == null) {
      throw Exception('Eye detection unavailable');
    }

    // Simple rule:
    // ask user to close eyes during capture for liveness
    final eyesClosed = leftEye < 0.35 && rightEye < 0.35;
    return eyesClosed;
  }

  Future<List> _imageToFaceTensor(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final faces = await _faceDetector.processImage(inputImage);

    if (faces.isEmpty) {
      throw Exception('No face detected in captured image');
    }

    final face = faces.first;
    final bytes = imageFile.readAsBytesSync();
    final decodedImage = img.decodeImage(bytes);

    if (decodedImage == null) {
      throw Exception('Could not decode captured image');
    }

    final rect = face.boundingBox;

    final left = rect.left.floor().clamp(0, decodedImage.width - 1);
    final top = rect.top.floor().clamp(0, decodedImage.height - 1);
    final right = rect.right.ceil().clamp(1, decodedImage.width);
    final bottom = rect.bottom.ceil().clamp(1, decodedImage.height);

    final cropWidth = (right - left).clamp(1, decodedImage.width);
    final cropHeight = (bottom - top).clamp(1, decodedImage.height);

    final cropped = img.copyCrop(
      decodedImage,
      x: left,
      y: top,
      width: cropWidth,
      height: cropHeight,
    );

    final resized = img.copyResize(
      cropped,
      width: 112,
      height: 112,
    );

    return [
      List.generate(112, (y) {
        return List.generate(112, (x) {
          final pixel = resized.getPixel(x, y);

          final r = (pixel.r / 127.5) - 1.0;
          final g = (pixel.g / 127.5) - 1.0;
          final b = (pixel.b / 127.5) - 1.0;

          return [r, g, b];
        });
      }),
    ];
  }

  Future<StaffModel?> _matchFromCapturedFile(File imageFile) async {
    if (!_modelReady) {
      throw Exception(
        _modelError == null ? 'Model is still loading' : 'Model failed to load',
      );
    }

    final inputTensor = await _imageToFaceTensor(imageFile);
    final currentEmbedding = _recognitionService.runModel(inputTensor);

    StaffModel? matchedStaff;
    double bestDistance = double.infinity;

    for (final staff in StaffStore.staffList) {
      if (!staff.isActive) continue;
      if (staff.faceEmbedding == null || staff.faceEmbedding!.isEmpty) continue;

      final distance = _recognitionService.calculateDistance(
        currentEmbedding,
        staff.faceEmbedding!,
      );

      if (distance < bestDistance) {
        bestDistance = distance;
        matchedStaff = staff;
      }
    }

    if (!mounted) return null;

    setState(() {
      _matchedStaff = matchedStaff;
      _bestDistance = bestDistance.isFinite ? bestDistance : null;
    });

    if (matchedStaff == null) return null;

    const threshold = 1.2;
    if (bestDistance >= threshold) return null;

    return matchedStaff;
  }

  Future<void> _captureAndMark() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    try {
      setState(() {
        _isTakingPicture = true;
        _systemStatus = 'Capturing photo...';
      });

      final picture = await _cameraController!.takePicture();
      final imageFile = File(picture.path);

      if (!mounted) return;

      setState(() {
        _systemStatus = 'Checking liveness...';
      });

      final livenessPassed = await _checkLivenessFromCapturedImage(imageFile);

      if (!mounted) return;

      if (!livenessPassed) {
        setState(() {
          _systemStatus = 'Liveness failed';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please capture while blinking / eyes closed briefly'),
          ),
        );
        await _speak('Liveness failed. Please blink and try again.');
        return;
      }

      setState(() {
        _systemStatus = 'Matching face...';
      });

      final matchedStaff = await _matchFromCapturedFile(imageFile);

      if (!mounted) return;

      if (matchedStaff == null) {
        setState(() {
          _systemStatus = 'No confident match';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _bestDistance == null
                  ? 'No registered face found to compare'
                  : 'No confident match found',
            ),
          ),
        );
        await _speak('Face not recognized. Please try again.');
        return;
      }

      final todayRecords = _getTodayStaffRecords(matchedStaff.staffId);
      final hasEntry =
          todayRecords.any((record) => record.attendanceType == 'Entry');
      final hasExit =
          todayRecords.any((record) => record.attendanceType == 'Exit');

      final assignedShift = ShiftStore.getShiftById(matchedStaff.shiftId);

      final decision = ShiftAttendanceService.getDecision(
        shift: assignedShift,
        now: DateTime.now(),
      );
      final shiftDate = ShiftAttendanceService.getShiftDate(
        shift: assignedShift,
        now: DateTime.now(),
      );

      if (decision.status == 'no_shift') {
        setState(() {
          _systemStatus = 'No shift assigned';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No shift assigned to this staff')),
        );
        await _speak('No shift assigned to this staff.');
        return;
      }

      if (decision.status == 'not_allowed') {
        setState(() {
          _systemStatus = 'Outside shift window';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(decision.message)),
        );
        await _speak('Outside shift attendance window.');
        return;
      }

      final attendanceType = decision.status == 'entry' ? 'Entry' : 'Exit';    

      if (attendanceType == 'Entry' && hasEntry) {
        setState(() {
          _systemStatus = 'Duplicate entry blocked';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Entry already marked today for ${matchedStaff.fullName}'),
          ),
        );
        await _speak('Entry already marked today.');
        return;
      }

      if (attendanceType == 'Exit' && !hasEntry) {
        setState(() {
          _systemStatus = 'Exit before entry blocked';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Cannot mark exit before entry for ${matchedStaff.fullName}',
            ),
          ),
        );
        await _speak('Exit cannot be marked before entry.');
        return;
      }

      if (attendanceType == 'Exit' && hasExit) {
        setState(() {
          _systemStatus = 'Duplicate exit blocked';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Exit already marked today for ${matchedStaff.fullName}'),
          ),
        );
        await _speak('Exit already marked today.');
        return;
      }

      final record = AttendanceModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        staffId: matchedStaff.staffId,
        staffName: matchedStaff.fullName,
        department: matchedStaff.department,
        dateTime: DateTime.now(),
        attendanceType: attendanceType,
        method: 'Face Recognition Kiosk',
        reason: 'Captured image + liveness + face recognition',
        shiftId: matchedStaff.shiftId,
        shiftName: matchedStaff.shiftName,
        shiftDate: shiftDate,
      );

      AttendanceStore.attendanceRecords.insert(0, record);
      await AttendanceStore.saveAttendance();

      if (!mounted) return;

      setState(() {
        _systemStatus = 'Attendance saved successfully';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$_attendanceMode marked automatically for ${matchedStaff.fullName}',
          ),
        ),
      );
      await _speak('$attendanceType marked for ${matchedStaff.fullName}');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _systemStatus = 'Attendance failed';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Attendance failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isTakingPicture = false;
        });
      }
    }
  }

  Widget _buildStatusCard() {
    final statusText = _modelReady
        ? 'Model ready'
        : (_modelError != null ? 'Model load failed' : 'Loading model...');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(
              _modelReady
                  ? Icons.check_circle
                  : (_modelError != null ? Icons.error : Icons.sync),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(statusText)),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.memory),
            const SizedBox(width: 8),
            Expanded(child: Text(_systemStatus)),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchCard() {
    final text = _matchedStaff == null
        ? 'No staff matched yet'
        : 'Matched Staff: ${_matchedStaff!.fullName}\n'
            'Staff ID: ${_matchedStaff!.staffId}\n'
            'Distance: ${_bestDistance?.toStringAsFixed(3) ?? "-"}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.person_search),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview() {
    if (!_cameraReady || _cameraController == null) {
      return Card(
        child: SizedBox(
          height: 360,
          child: Center(
            child: Text(_cameraError ?? 'Initializing camera...'),
          ),
        ),
      );
    }

    return Card(
      elevation: 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: _cameraController!.value.aspectRatio,
          child: Transform.scale(
            scaleX: -1,
            child: CameraPreview(_cameraController!),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isTakingPicture;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Face Attendance Kiosk'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildStatusCard(),
            const SizedBox(height: 12),
            _buildSystemCard(),
            const SizedBox(height: 12),
            _buildMatchCard(),
            const SizedBox(height: 12),
            Expanded(
              child: Center(
                child: _buildPreview(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _attendanceMode,
              decoration: const InputDecoration(
                labelText: 'Attendance Mode',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Entry', child: Text('Entry')),
                DropdownMenuItem(value: 'Exit', child: Text('Exit')),
              ],
              onChanged: busy
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          _attendanceMode = value;
                        });
                      }
                    },
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: busy ? null : _captureAndMark,
                icon: const Icon(Icons.camera_alt),
                label: Text(
                  busy ? 'Processing...' : 'Capture & Mark $_attendanceMode',
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.black12,
              ),
              child: Text(
                'Look at the camera and press Capture & Mark.\nFor liveness, blink during capture.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}