import 'dart:convert';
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

// SAKUIN K7 - Flutter UI mengikuti rancangan FINAL 19 frame K7 (November 2026).
// Akun, rekening, transaksi, pindah saldo, anggaran, dan hutang/piutang menggunakan API PHP/MariaDB.
// Data contoh lokal tidak dikirim ke server. Sesi token hanya disimpan di memori.
// OCR disiapkan pada perangkat Android/iOS, perlu pengujian.

// SAKUIN K7 - REDESIGN FINAL 26 November 2026
// Sumber tampilan: 19 frame UI final kelompok K7; perilaku data tetap memakai SakuinStore.
// Jangan menganggap nominal pada mockup sebagai saldo nyata.

part 'aplikasi.dart';
part 'lokalisasi.dart';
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
