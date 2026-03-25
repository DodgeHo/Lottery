import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

import 'ticket_recognizer.dart';

/// Android 本地 OCR，基于 Google ML Kit Text Recognition（离线、免 API Key）。
class MlKitTicketRecognizer implements TicketRecognizer {
  @override
  Future<String> recognizeFromImageBytes(List<int> imageBytes) async {
    // ML Kit 使用 InputImage.fromFilePath，先把字节写入临时文件
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/lottery_ocr_temp.jpg');
    await file.writeAsBytes(imageBytes);

    final inputImage = InputImage.fromFilePath(file.path);
    final recognizer = TextRecognizer(script: TextRecognitionScript.chinese);
    try {
      final result = await recognizer.processImage(inputImage);
      final text = result.text.trim();
      if (text.isEmpty) {
        throw const FormatException('ML Kit 未识别到文本，请调整光线后重试。');
      }
      return text;
    } finally {
      await recognizer.close();
    }
  }
}
