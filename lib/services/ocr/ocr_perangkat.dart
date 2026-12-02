import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class ReceiptOcrResult {
  const ReceiptOcrResult({required this.text, required this.merchant, required this.total});
  final String text;
  final String merchant;
  final int? total;
}

Future<ReceiptOcrResult> recognizeReceipt(XFile photo) async {
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final result = await recognizer.processImage(InputImage.fromFilePath(photo.path));
    final text = result.text;
    final lines = text.split(RegExp(r'\r?\n')).where((e) => e.trim().isNotEmpty).toList();
    // Heuristik saja, total akhir tetap wajib dikonfirmasi pengguna.
    int? parseMoney(String raw) {
      final matches = RegExp(r'(?:Rp\s*)?\d[\d., ]*').allMatches(raw);
      final numbers = <int>[];
      for (final match in matches) {
        var value = match.group(0)!.replaceAll(RegExp(r'rp|\s', caseSensitive:false), '');
        if (value.isEmpty) continue;
        // Pecahan sen: misalnya 12.500,00 atau 12,500.00.
        if (RegExp(r'[.,]\d{2}$').hasMatch(value) &&
            (value.contains('.') || value.contains(','))) {
          value = value.substring(0, value.length - 3);
        }
        final digits = value.replaceAll(RegExp(r'\D'), '');
        final n = int.tryParse(digits);
        if (n != null && n >= 100 && n <= 1000000000000) numbers.add(n);
      }
      if (numbers.isEmpty) return null;
      numbers.sort();
      return numbers.last;
    }
    int? amount;
    for (final line in lines.reversed) {
      if (RegExp(r'\b(total|grand total|jumlah|total bayar|tagihan|tunai)\b',caseSensitive:false).hasMatch(line)) {
        amount = parseMoney(line);
        if (amount != null) break;
      }
    }
    amount ??= parseMoney(lines.isEmpty ? '' : lines.last);
    var merchant = '';
    for (final line in lines.take(6)) {
      final candidate = line.trim();
      if (candidate.length >= 3 && RegExp(r'[a-zA-Z]').hasMatch(candidate)
          && !RegExp(r'\b(telp|phone|nota|struk|tanggal|total|kasir)\b',caseSensitive:false).hasMatch(candidate)) {
        merchant = candidate.length > 80 ? candidate.substring(0, 80) : candidate;
        break;
      }
    }
    return ReceiptOcrResult(text: text, merchant: merchant, total: amount);
  } finally {
    await recognizer.close();
  }
}
