import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class ReceiptOcrResult {
  const ReceiptOcrResult({required this.text, required this.merchant, required this.total});
  final String text;
  final String merchant;
  final int? total;
}


class _ReceiptAmountCandidate {
  const _ReceiptAmountCandidate(this.amount,this.score);
  final int amount;
  final int score;
}

int? _parseRupiah(String raw) {
  var value=raw.toLowerCase()
      .replaceAll(RegExp(r'(rp\.?|idr|\s)',caseSensitive:false),'');
  if(value.isEmpty || !RegExp(r'\d').hasMatch(value))return null;


  final fraction=RegExp(r'[.,](\d{2})$').firstMatch(value);
  if(fraction!=null) {
    final separator=value[value.length-3];
    final prefix=value.substring(0,value.length-3);
    if((prefix.contains('.') || prefix.contains(',')) ||
        (separator==',' && prefix.replaceAll(RegExp(r'\D'),'').length>=3) ||
        (fraction.group(1)=='00' && prefix.length>=3)) {
      value=prefix;
    }
  }
  final digits=value.replaceAll(RegExp(r'\D'),'');
  if(digits.length<3 || digits.length>9)return null;
  final amount=int.tryParse(digits);
  if(amount==null || amount<500 || amount>100000000)return null;
  return amount;
}

List<int> _numbersOnLine(String line) {
  final found=<int>[];
  final regex=RegExp(r'(?:rp\.?\s*|idr\s*)?\d[\d., ]*',caseSensitive:false);
  for(final match in regex.allMatches(line)) {
    final raw=match.group(0)!;
    final start=match.start,end=match.end;

    if(start>0 && RegExp(r'\d').hasMatch(line[start-1]))continue;
    if(end<line.length && RegExp(r'\d').hasMatch(line[end]))continue;
    final parsed=_parseRupiah(raw);
    if(parsed!=null)found.add(parsed);
  }
  return found;
}

bool _irrelevantMoneyLine(String line) => RegExp(
    r'\b(kembalian|kembali|change|refund|diskon|discount|potongan|subtotal|sub total|ppn|pajak|tax|qty|quantity|harga|price|item|telp|telepon|phone|hp|nomor|no\.|invoice|reff?|referensi|rrn|tanggal|date|jam|time|kasir|operator)\b',
    caseSensitive:false).hasMatch(line) ||
    RegExp(r'\b\d{1,2}[/\-:]\d{1,2}[/\-:]\d{2,4}\b').hasMatch(line) ||
    line.contains('%');

int? _findTotal(List<String> lines) {
  _ReceiptAmountCandidate? best;
  for(var i=0;i<lines.length;i++) {
    final line=lines[i].trim();
    if(line.isEmpty || _irrelevantMoneyLine(line))continue;
    final strong=RegExp(
        r'(grand\s*total|total\s*(bayar|belanja|pembayaran|tagihan)|jumlah\s*(bayar|belanja|tagihan)|total\s*due|amount\s*due)',
        caseSensitive:false).hasMatch(line);
    final generic=RegExp(r'\b(total|jumlah|tagihan|dibayar)\b',caseSensitive:false).hasMatch(line);

    if(!strong && !generic)continue;
    var numbers=_numbersOnLine(line);
    var score=strong?200:150;
    if(numbers.isEmpty && i+1<lines.length && !_irrelevantMoneyLine(lines[i+1])) {
      numbers=_numbersOnLine(lines[i+1]);
      score-=25;
    }

    if(numbers.isEmpty)continue;
    final amount=numbers.last;
    final candidate=_ReceiptAmountCandidate(amount,score+i);
    if(best==null || candidate.score>best.score)best=candidate;
  }

  return best!=null && best.score>=55 ? best.amount : null;
}

String _findMerchant(List<String> lines) {
  const brands=<String,String>{
    'indomaret':'Indomaret',
    'alfamart':'Alfamart',
    'alfamidi':'Alfamidi',
    'superindo':'Super Indo',
    'super indo':'Super Indo',
    'hypermart':'Hypermart',
    'familymart':'FamilyMart',
    'circle k':'Circle K',
  };
  for(final line in lines.take(12)) {
    final lower=line.toLowerCase().replaceAll(RegExp(r'[^a-z\s]'),'');
    for(final brand in brands.entries) {
      if(lower.contains(brand.key))return brand.value;
    }
  }
  for(final line in lines.take(7)) {
    final candidate=line.trim();
    if(candidate.length<4 || candidate.length>60 ||
        !RegExp(r'[a-zA-Z]').hasMatch(candidate) ||
        RegExp(r'\d{4,}').hasMatch(candidate) ||
        RegExp(r'\b(telp|telepon|phone|alamat|jl\.?|jalan|struk|nota|tanggal|total|kasir|receipt|npwp|no\.|kode|pos|qris|terima kasih)\b',
            caseSensitive:false).hasMatch(candidate))continue;
    return candidate;
  }
  return '';
}

ReceiptOcrResult parseReceiptText(String text) {
  final lines=text.split(RegExp(r'\r?\n'))
      .map((s)=>s.trim()).where((s)=>s.isNotEmpty).toList();
  return ReceiptOcrResult(
    text:text,
    merchant:_findMerchant(lines),
    total:_findTotal(lines),
  );
}

Future<ReceiptOcrResult> recognizeReceipt(XFile photo) async {
  final recognizer=TextRecognizer(script:TextRecognitionScript.latin);
  try {
    final recognized=await recognizer.processImage(InputImage.fromFilePath(photo.path));
    return parseReceiptText(recognized.text);
  } finally {
    await recognizer.close();
  }
}
