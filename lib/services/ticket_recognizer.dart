import 'dart:convert';

import 'package:http/http.dart' as http;

abstract class TicketRecognizer {
  Future<String> recognizeFromImageBytes(List<int> imageBytes);
}

class PlaceholderTicketRecognizer implements TicketRecognizer {
  @override
  Future<String> recognizeFromImageBytes(List<int> imageBytes) {
    throw UnimplementedError('OCR is not enabled yet.');
  }
}

class OcrSpaceTicketRecognizer implements TicketRecognizer {
  OcrSpaceTicketRecognizer({
    http.Client? httpClient,
    String apiKey = 'helloworld',
    String language = 'chs',
  })  : _httpClient = httpClient ?? http.Client(),
        _apiKey = apiKey,
        _language = language;

  final http.Client _httpClient;
  final String _apiKey;
  final String _language;

  @override
  Future<String> recognizeFromImageBytes(List<int> imageBytes) async {
    final response = await _httpClient.post(
      Uri.parse('https://api.ocr.space/parse/image'),
      headers: {
        'apikey': _apiKey,
      },
      body: {
        'base64Image': 'data:image/jpeg;base64,${base64Encode(imageBytes)}',
        'language': _language,
        'isOverlayRequired': 'false',
        'detectOrientation': 'true',
        'scale': 'true',
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FormatException('OCR 服务调用失败: HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final hasError = decoded['IsErroredOnProcessing'] == true;
    if (hasError) {
      final rawErrors = decoded['ErrorMessage'];
      final errors = rawErrors is List ? rawErrors.join('; ') : rawErrors?.toString() ?? '未知错误';
      throw FormatException('OCR 识别失败: $errors');
    }

    final parsedResults = decoded['ParsedResults'];
    if (parsedResults is! List || parsedResults.isEmpty) {
      throw const FormatException('OCR 未返回可解析文本。');
    }

    final merged = parsedResults
        .whereType<Map>()
        .map((item) => item['ParsedText']?.toString() ?? '')
        .where((line) => line.trim().isNotEmpty)
        .join('\n')
        .trim();

    if (merged.isEmpty) {
      throw const FormatException('OCR 未识别到文本，请调整光线后重试。');
    }

    return merged;
  }
}
