import 'package:tflite_flutter/tflite_flutter.dart';

class FaceRecognitionService {
  Interpreter? _interpreter;

  Future<void> loadModel() async {
    _interpreter = await Interpreter.fromAsset(
      'assets/models/mobile_face_net.tflite',
    );
  }

  bool get isLoaded => _interpreter != null;

  List<double> runModel(List input) {
    if (_interpreter == null) {
      throw Exception('Face recognition model is not loaded');
    }

    final output = List.generate(1, (_) => List.filled(192, 0.0));

    _interpreter!.run(input, output);

    return List<double>.from(output[0]);
  }

  double calculateDistance(List<double> a, List<double> b) {
    double sum = 0;
    for (int i = 0; i < a.length; i++) {
      sum += (a[i] - b[i]) * (a[i] - b[i]);
    }
    return sum;
  }
}