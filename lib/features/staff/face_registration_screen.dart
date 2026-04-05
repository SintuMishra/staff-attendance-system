import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../core/face_recognition_service.dart';
import 'staff_model.dart';
import 'staff_store.dart';

class FaceRegistrationScreen extends StatefulWidget {
  final StaffModel staff;
  final int staffIndex;

  const FaceRegistrationScreen({
    super.key,
    required this.staff,
    required this.staffIndex,
  });

  @override
  State<FaceRegistrationScreen> createState() => _FaceRegistrationScreenState();
}

class _FaceRegistrationScreenState extends State<FaceRegistrationScreen> {
  final ImagePicker _picker = ImagePicker();
  final FaceRecognitionService _recognitionService = FaceRecognitionService();

  late final FaceDetector _faceDetector;

  XFile? _capturedImage;
  bool _isLoading = false;
  bool _modelReady = false;
  String? _modelError;

  @override
  void initState() {
    super.initState();

    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.accurate,
        enableTracking: true,
        minFaceSize: 0.15,
      ),
    );

    _loadModel();

    if (widget.staff.faceImagePath != null &&
        widget.staff.faceImagePath!.isNotEmpty) {
      _capturedImage = XFile(widget.staff.faceImagePath!);
    }
  }

  @override
  void dispose() {
    _faceDetector.close();
    super.dispose();
  }

  Future<void> _loadModel() async {
    try {
      await _recognitionService.loadModel();

      if (!mounted) return;

      setState(() {
        _modelReady = true;
        _modelError = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _modelReady = false;
        _modelError = e.toString();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Model load failed: $e')),
      );
    }
  }

  Future<void> _captureFace() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );

      if (!mounted) return;

      setState(() {
        _capturedImage = image;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Camera error: $e')),
      );
    }
  }

  Future<List> _imageToFaceTensor(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final faces = await _faceDetector.processImage(inputImage);

    if (faces.isEmpty) {
      throw Exception('No face detected in image');
    }

    final face = faces.first;
    final bytes = imageFile.readAsBytesSync();
    final decodedImage = img.decodeImage(bytes);

    if (decodedImage == null) {
      throw Exception('Could not decode image');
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

  Future<void> _saveFace() async {
    if (_capturedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please capture a face image first')),
      );
      return;
    }

    if (!_modelReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _modelError == null
                ? 'Model is still loading'
                : 'Model failed to load',
          ),
        ),
      );
      return;
    }

    try {
      final inputTensor = await _imageToFaceTensor(File(_capturedImage!.path));
      final embedding = _recognitionService.runModel(inputTensor);

      final updated = widget.staff.copyWith(
        faceImagePath: _capturedImage!.path,
        faceEmbedding: embedding,
      );

      StaffStore.staffList[widget.staffIndex] = updated;
      await StaffStore.saveStaff();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Face registered for ${updated.fullName} (${embedding.length} values)',
          ),
        ),
      );

      Navigator.pop(context, updated);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Embedding generation failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusText = _modelReady
        ? 'Model ready'
        : (_modelError != null ? 'Model load failed' : 'Loading model...');

    return Scaffold(
      appBar: AppBar(
        title: Text('Register Face - ${widget.staff.fullName}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              elevation: 2,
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
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Card(
                elevation: 3,
                child: Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  child: _capturedImage == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.face, size: 72),
                            SizedBox(height: 16),
                            Text(
                              'No face registered yet',
                              style: TextStyle(fontSize: 18),
                            ),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(_capturedImage!.path),
                            fit: BoxFit.cover,
                            width: double.infinity,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _captureFace,
                icon: const Icon(Icons.camera_alt),
                label: Text(_isLoading ? 'Opening Camera...' : 'Capture Face'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _saveFace,
                icon: const Icon(Icons.save),
                label: const Text('Save Face Registration'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}