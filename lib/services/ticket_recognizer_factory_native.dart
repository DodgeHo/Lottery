import 'dart:io';

import 'ticket_recognizer.dart';
import 'ticket_recognizer_mlkit.dart';

/// Android 使用本地 ML Kit，其他原生平台（Windows 等）使用 OCR.Space 云端接口。
TicketRecognizer createDefaultRecognizer() {
  if (Platform.isAndroid) {
    return MlKitTicketRecognizer();
  }
  return OcrSpaceTicketRecognizer();
}
