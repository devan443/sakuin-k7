fimport 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'koneksi_api.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/ocr/ocr_perangkat.dart' if (dart.library.html) 'services/ocr/ocr_web.dart' as receipt_ocr;


part 'aplikasi.dart';
part 'data_keuangan.dart';
part 'komponen.dart';
part 'masuk_daftar.dart';
part 'transaksi.dart';
part 'rekening.dart';
part 'rekap_anggaran.dart';
part 'utang_piutang.dart';
part 'kolaborasi.dart';
part 'pengaturan.dart';
part 'pindai_struk.dart';

void main() {WidgetsFlutterBinding.ensureInitialized();runApp(const SakuinApp());}
