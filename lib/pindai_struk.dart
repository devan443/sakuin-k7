part of 'main.dart';

// ================================
// Bagian: pages/scan/scan_page.dart
// ================================
/// Smart Scan: image_picker -> OCR on-device (Android/iOS) -> koreksi manual
/// -> simpan transaksi -> upload Cloudinary via PHP -> metadata MariaDB.
class ScanPage extends StatefulWidget {
  const ScanPage({required this.store, super.key});
  final SakuinStore store;
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  Uint8List? bytes;
  XFile? selectedPhoto;
  int stage = 0;
  int? savedTransactionId;
  bool busy = false;
  String ocrText = '';
  String ocrStatus = '';
  String? uploadError;
  final amount = TextEditingController();
  final merchant = TextEditingController();
  final desc = TextEditingController();
  String accountId = '';
  String category = 'Makanan & Minuman';

  @override
  void initState() {
    super.initState();
    accountId = widget.store.accounts.isEmpty ? '' : widget.store.accounts.first.id;
  }

  @override
  void dispose() {
    amount.dispose();
    merchant.dispose();
    desc.dispose();
    super.dispose();
  }

  Future<void> pick(ImageSource source) async {
    if (busy) return;
    try {
      // Teks kecil lebih terbaca pada resolusi cukup tinggi.
      // Tetap kompres foto agar unggahan Cloudinary tidak melewati 4 MB.
      final file = await ImagePicker().pickImage(source: source,
          imageQuality: 85, maxWidth: 1920, maxHeight: 2800);
      if (file == null) return;
      final data = await file.readAsBytes();
      if (data.lengthInBytes > 4 * 1024 * 1024) {
        if (mounted) notice(context, 'Foto maksimal 4 MB. Ambil ulang dengan resolusi lebih kecil.');
        return;
      }
      if (!mounted) return;
      setState(() {
        busy = true;
        bytes = data;
        selectedPhoto = file;
        stage = 1;
        ocrStatus = 'Membaca tulisan pada struk...';
        ocrText = '';
        savedTransactionId = null;
        uploadError = null;
      });
      try {
        final result = await receipt_ocr.recognizeReceipt(file);
        if (!mounted) return;
        ocrText = result.text;
        if (result.merchant.isNotEmpty) merchant.text = result.merchant;
        if (result.total != null) {
          amount.text = formatInputAmount(result.total!);
        } else {
          amount.clear(); // Jangan mengisi otomatis jika label TOTAL tidak meyakinkan.
        }
        ocrStatus = result.text.trim().isEmpty
            ? 'Tidak ada teks terbaca. Periksa foto dan isi secara manual.'
            : 'OCR selesai. Total dan nama toko adalah perkiraan; cocokkan dengan foto struk sebelum menyimpan.';
      } catch (e) {
        if (!mounted) return;
        ocrStatus = kIsWeb
            ? 'OCR otomatis belum tersedia di Chrome. Isi rincian secara manual; foto tetap bisa diunggah.'
            : 'OCR gagal membaca foto: $e. Kamu tetap bisa mengisi secara manual.';
      } finally {
        if (mounted) setState(() { busy = false; stage = 2; });
      }
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        notice(context, 'Kamera/galeri tidak dapat dibuka: $e');
      }
    }
  }

  String formatInputAmount(int value) => value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.');

  Future<void> confirm() async {
    if(!widget.store.canEdit){notice(context,'Viewer tidak dapat menyimpan hasil Smart Scan.');return;}
    final value = amountOf(amount.text);
    if (busy) return;
    if (value <= 0 || accountId.isEmpty || bytes == null) {
      notice(context, 'Pilih foto, nominal, dan rekening terlebih dahulu.');
      return;
    }
    if (widget.store.balance(accountId) < value) {
      notice(context, 'Saldo rekening tidak mencukupi. Transaksi tidak disimpan.');
      return;
    }
    setState(() => busy = true);
    try {
      final result = await widget.store.saveScannedEntry(
        PocketEntry(
          id: makeId(),
          title: merchant.text.trim().isEmpty ? 'Belanja dari struk' : merchant.text.trim(),
          category: category,
          accountId: accountId,
          amount: value,
          kind: 'expense',
          time: DateTime.now(),
          note: desc.text.trim(),
        ),
        bytes!,
        ocrText,
      );
      if (!mounted) return;
      setState(() {
        savedTransactionId = result.transactionId>0?result.transactionId:null;
        uploadError = result.uploadError;
        stage = result.receiptSaved ? 3 : 4;
      });
    } catch (e) {
      if (mounted) notice(context, 'Transaksi gagal: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> retryUpload() async {
    if (busy || savedTransactionId == null || bytes == null) return;
    setState(() => busy = true);
    try {
      await widget.store.retryReceiptUpload(savedTransactionId!, bytes!, ocrText);
      if (mounted) setState(() { stage = 3; uploadError = null; });
    } catch (e) {
      if (mounted) {
        setState(() => uploadError = '$e');
        notice(context, 'Foto belum berhasil diunggah. Transaksi tidak digandakan.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void reset() {
    setState(() {
      stage = 0;
      bytes = null;
      selectedPhoto = null;
      savedTransactionId = null;
      uploadError = null;
      ocrText = '';
      ocrStatus = '';
      amount.clear();
      merchant.clear();
      desc.clear();
    });
  }

  @override
  Widget build(BuildContext context) => !widget.store.canEdit
      ? const ReadOnlyPage(title:'Smart Scan tidak tersedia untuk Viewer')
      : Scaffold(
    body: SafeArea(
      child: Column(children: [
        const ScreenHeader(title: 'Smart Scan', subtitle: 'Pindai dan simpan foto struk', back: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Row(children: [
            for (var i = 0; i < 4; i++)
              Expanded(child: Column(children: [
                Container(height: 3, margin: const EdgeInsets.only(right: 4), color: i <= stage ? kInk : kLine),
                const SizedBox(height: 7),
                LText(['Foto', 'OCR', 'Periksa', 'Simpan'][i],
                    style: TextStyle(fontSize: 10, color: i <= stage ? kInk : kMute)),
              ])),
          ]),
        ),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
          if (stage == 0) ...[
            const LText('Pindai struk belanjamu', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            const CaptionText('Pastikan seluruh struk terlihat jelas dan tidak buram.'),
            const SizedBox(height: 16),
            Container(
              height: 240,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: kBlueTint, borderRadius: BorderRadius.circular(16), border: Border.all(color: kLine)),
              child: const Icon(Icons.receipt_long_outlined, size: 92, color: kInk),
            ),
            const SizedBox(height: 18),
            PrimaryButton('Ambil foto struk', icon: Icons.camera_alt_outlined, onTap: () => pick(ImageSource.camera)),
            const SizedBox(height: 10),
            PrimaryButton('Pilih dari galeri', outline: true, icon: Icons.image_outlined, onTap: () => pick(ImageSource.gallery)),
          ] else if (stage == 1) ...[
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 15),
            Center(child: LText(ocrStatus)),
          ] else if (stage == 2) ...[
            const LText('Periksa Hasil Pemindaian', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            SakuinCard(color: kBlueTint, child: LText(ocrStatus, style: const TextStyle(fontSize: 11))),
            const SizedBox(height: 10),
            if (bytes != null)
              ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(bytes!, height: 190, fit: BoxFit.contain)),
            const SizedBox(height: 8),
            TextButton.icon(onPressed: reset, icon: const Icon(Icons.refresh), label: const LText('Ganti foto')),
            const SizedBox(height: 8),
            FlatField(label: 'Total pembayaran', controller: amount, numeric: true, hint: 'Contoh: 75.000'),
            const SizedBox(height: 9),
            FlatField(label: 'Nama toko / merchant', controller: merchant, hint: 'Contoh: Indomaret'),
            const SizedBox(height: 9),
            const FieldLabel('Kategori'),
            InkWell(
              onTap: () async {
                final selected = await Navigator.push<String>(context,
                    MaterialPageRoute(builder: (_) => CategoryPage(selected: category)));
                if (selected != null) setState(() => category = selected);
              },
              child: SakuinCard(color: kWhite, border: true, child: Row(children: [
                Expanded(child: LText(category)), const Icon(Icons.chevron_right, size: 18),
              ])),
            ),
            const SizedBox(height: 10),
            const FieldLabel('Rekening'),
            AccountPicker(store: widget.store, value: accountId, onChange: (value) => setState(() => accountId = value)),
            const SizedBox(height: 9),
            FlatField(label: 'Deskripsi (opsional)', controller: desc, hint: 'Catatan transaksi'),
            if (ocrText.isNotEmpty) ...[
              const SizedBox(height: 10),
              ExpansionTile(
                title: const LText('Lihat teks OCR mentah', style: TextStyle(fontSize: 11)),
                children: [SelectableText(ocrText, style: const TextStyle(fontSize: 11))],
              ),
            ],
            const SizedBox(height: 12),
            const CaptionText('Hasil OCR hanya usulan. Konfirmasi nominal sebelum menyimpan.'),
            const SizedBox(height: 10),
            PrimaryButton(busy ? 'Sedang menyimpan...' : 'Simpan Transaksi & Foto Struk', onTap: busy ? null : confirm),
          ] else if (stage == 3) ...[
            const SizedBox(height: 30),
            const Center(child: Icon(Icons.check_circle_outline, size: 64, color: kPositive)),
            const SizedBox(height: 20),
            const Center(child: LText('Transaksi dan struk tersimpan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            const SizedBox(height: 12),
            const Center(child: CaptionText('Transaksi di MariaDB, foto struk di Cloudinary.')),
            const SizedBox(height: 20),
            PrimaryButton('Kembali ke Transaksi', onTap: () => Navigator.pop(context)),
            const SizedBox(height: 10),
            PrimaryButton('Pindai lagi', outline: true, onTap: reset),
          ] else if (stage == 4) ...[
            const SizedBox(height: 24),
            const Center(child: Icon(Icons.cloud_off_outlined, size: 60, color: kOrange)),
            const SizedBox(height: 15),
            const LText('Transaksi tersimpan, foto belum tersimpan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            CaptionText(savedTransactionId==null
                ? 'Transaksi sudah tercatat, tetapi ID-nya tidak tersedia. Jangan simpan ulang karena bisa membuat transaksi ganda.'
                : 'Jangan simpan transaksi lagi. Cukup ulangi unggah foto untuk transaksi yang sama.'),
            const SizedBox(height: 8),
            LText(uploadError ?? 'Upload Cloudinary gagal', style: const TextStyle(fontSize: 11, color: kNegative)),
            const SizedBox(height: 16),
            if(savedTransactionId!=null)PrimaryButton(
                busy ? 'Mengunggah...' : 'Coba unggah foto lagi',
                onTap: busy ? null : retryUpload),
            const SizedBox(height: 10),
            PrimaryButton('Kembali ke Transaksi', outline: true, onTap: () => Navigator.pop(context)),
          ],
        ])),
      ]),
    ),
  );
}

