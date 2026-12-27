import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  OcrService();

  TextRecognizer? _recognizer;

  Future<String> extractTextFromPath(String filePath) async {
    try {
      _recognizer ??= TextRecognizer(script: TextRecognitionScript.latin);
      final inputImage = InputImage.fromFilePath(filePath);
      final recognized = await _recognizer!.processImage(inputImage);
      return recognized.text.trim();
    } catch (_) {
      // Gemini also reads the raw image directly, so OCR failures degrade gracefully.
      return '';
    }
  }

  Future<void> dispose() async {
    await _recognizer?.close();
    _recognizer = null;
  }
}
