import 'package:image_picker/image_picker.dart';
class ReceiptOcrResult {
  const ReceiptOcrResult({required this.text, required this.merchant, required this.total});
  final String text;
  final String merchant;
  final int? total;
}
Future<ReceiptOcrResult> recognizeReceipt(XFile photo) =>
    throw UnsupportedError('OCR otomatis tersedia di aplikasi Android/iOS. Untuk Chrome, isi rincian struk secara manual.');
