import 'ticket_recognizer.dart';

/// Web 平台统一使用 OCR.Space 云端接口。
TicketRecognizer createDefaultRecognizer() => OcrSpaceTicketRecognizer();
