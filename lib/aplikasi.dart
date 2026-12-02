part of 'main.dart';

// ================================
// Bagian: app/sakuin_app.dart
// ================================
class SakuinApp extends StatefulWidget {const SakuinApp({super.key});@override State<SakuinApp> createState()=>_SakuinAppState();}
class _SakuinAppState extends State<SakuinApp> {
  final store=SakuinStore();
  bool splash=true;
  @override void initState(){super.initState();store.load();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:store,builder:(context,_)=>MaterialApp(
    title:'SAKUIN',debugShowCheckedModeBanner:false,
    locale:Locale(store.languageCode),
    supportedLocales:const [Locale('id'),Locale('en')],
    localizationsDelegates:const [GlobalMaterialLocalizations.delegate,GlobalWidgetsLocalizations.delegate,GlobalCupertinoLocalizations.delegate],
    themeMode:store.darkMode?ThemeMode.dark:ThemeMode.light,
    darkTheme:ThemeData.dark(useMaterial3:true).copyWith(
      colorScheme:ColorScheme.fromSeed(seedColor:kInk,brightness:Brightness.dark),
      scaffoldBackgroundColor:const Color(0xFF111C30),
      appBarTheme:const AppBarTheme(backgroundColor:Color(0xFF111C30),foregroundColor:Colors.white),
      snackBarTheme:const SnackBarThemeData(behavior:SnackBarBehavior.floating),
    ),
    theme:ThemeData(
      useMaterial3:true,scaffoldBackgroundColor:kCanvas,primaryColor:kInk,
      fontFamily:'Roboto',colorScheme:ColorScheme.fromSeed(seedColor:kInk,primary:kInk,surface:kCanvas),
      appBarTheme:const AppBarTheme(backgroundColor:kCanvas,foregroundColor:kText,elevation:0,surfaceTintColor:kCanvas),
      snackBarTheme:const SnackBarThemeData(behavior:SnackBarBehavior.floating),
      inputDecorationTheme:InputDecorationTheme(
        isDense:true,contentPadding:const EdgeInsets.symmetric(horizontal:12,vertical:12),
        filled:true,fillColor:kWhite,
        enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(11),borderSide:const BorderSide(color:kLine)),
        focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(11),borderSide:const BorderSide(color:kInk,width:1.3)),
        border:OutlineInputBorder(borderRadius:BorderRadius.circular(11),borderSide:const BorderSide(color:kLine)),
        labelStyle:const TextStyle(fontSize:12,color:kMute),hintStyle:const TextStyle(fontSize:13,color:kMute),
      ),
    ),
    home:AnimatedBuilder(animation:store,builder:(context,_) {
      if(store.loading)return const Scaffold(body:Center(child:CircularProgressIndicator()));
      if(splash)return WelcomePage(onBegin:()=>setState(()=>splash=false));
      if(!store.signedIn)return AuthPage(store:store);
      return SakuinShell(store:store);
    }),
  ));
}

// ---- Komponen visual mengikuti halaman PNG 393 x 852 ----
// KOMPONEN UI FINAL. Semua tombol tetap memakai onTap dari kode sebelumnya.

// ================================
// Bagian: core/app_colors.dart
// ================================
const kInk = Color(0xFF1165CB);              // biru brand
const kText = Color(0xFF193452);             // navy
const kMute = Color(0xFF7C8FA9);             // secondary label
const kLine = Color(0xFFE2EBF6);
const kGray = Color(0xFFF1F6FE);
const kSoft = Color(0xFFEBF4FF);
const kTeal = Color(0xFF16A7A3);
const kPositive = Color(0xFF179C67);
const kNegative = Color(0xFFD9505A);
const kWhite = Colors.white;
const kBlueMedium = Color(0xFF59A9F2);
const kBlueTint = Color(0xFFDCEBFF);
const kMint = Color(0xFFDDF8F0);
const kCanvas = Color(0xFFEDF5FF);
const kOrange = Color(0xFFF0A321);
const kPurple = Color(0xFF8061D6);
const kPinkSoft = Color(0xFFFFEBEF);
const kYellowSoft = Color(0xFFFFF3D9);
const kBlueDark = Color(0xFF0D377E);
const kBlueLight = Color(0xFF087DDD);

// Pengaturan format hanya mengubah tampilan, nominal API tetap angka integer.

// ================================
// Bagian: core/app_preferences.dart
// ================================
/// Preferensi lokal, tidak memengaruhi nominal atau data MariaDB.
class AppLanguage {
  static String code='id';
}

const Map<String,String> englishUiLabels = <String,String>{
  'Transaksi':'Transactions','Rekening':'Accounts','Rekap':'Reports',
  'Hutang Piutang':'Debts & Receivables','Pengaturan':'Settings',
  'Tambah Transaksi':'Add Transaction','Riwayat Transaksi':'Transaction History',
  'Lihat semua':'View all','Pemasukan':'Income','Pengeluaran':'Expense',
  'Selamat datang di Sakuin':'Welcome to Sakuin',
  'Informasi Akun':'Account Information','Ubah Kata Sandi':'Change Password',
  'Kelola Workspace':'Manage Workspaces','Undang Anggota':'Invite Members',
  'Akun & Kolaborasi':'Account & Collaboration',
  'Preferensi Aplikasi':'App Preferences','Tema & Tampilan':'Theme & Appearance',
  'Bahasa Indonesia':'Language','Format Rupiah (IDR)':'Rupiah Format (IDR)',
  'Pengaturan Notifikasi':'Notification Settings','Manajemen Data':'Data Management',
  'Keluar':'Sign Out','Selesai':'Done','Batal':'Cancel','Simpan':'Save',
  'Smart Scan':'Smart Scan','Pindai dan simpan foto struk':'Scan and save receipts',
  'Harian':'Daily','Bulanan':'Monthly','Total saldo tercatat':'Recorded Balance',
  'Pindai struk belanjamu':'Scan your receipt','Ambil foto struk':'Take Receipt Photo',
  'Pilih dari galeri':'Choose From Gallery','Periksa Hasil Pemindaian':'Review Scan Result',
  'Total pembayaran':'Total Payment','Nama toko / merchant':'Store / Merchant',
  'Kategori':'Category','Deskripsi (opsional)':'Description (optional)',
  'Simpan Transaksi & Foto Struk':'Save Transaction & Receipt',
  'Foto Struk':'Receipt Image','Tutup':'Close','Ganti foto':'Change Photo',
  'Workspace & Kolaborasi':'Workspace & Collaboration',
  'Simpan Transaksi':'Save Transaction',
  'Masuk':'Sign In','Daftar sekarang':'Register now',
  'Lupa kata sandi?':'Forgot password?',
  'Tampilan':'Appearance','Bahasa aplikasi':'App language',
  'Kelola data':'Manage data','Coba lagi':'Try Again',
  'Pindah Saldo':'Transfer Balance','Smart Budget':'Smart Budget',
  'Spending Insight':'Spending Insight','Smart Duplicate':'Smart Duplicate',
};

String tr(String source) => AppLanguage.code=='en' ? (englishUiLabels[source]??source) : source;

// ================================
// Bagian: core/money_and_formatters.dart
// ================================
String activeMoneyFormat='prefix'; // prefix / spaced / suffix
String money(int amount) {
  final raw = amount.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.',
  );
  final sign=amount<0?'-':'';
  if(activeMoneyFormat=='spaced') return '${sign}Rp $raw';
  if(activeMoneyFormat=='suffix') return '$sign$raw IDR';
  return '${sign}Rp$raw';
}
int amountOf(String value) => int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

// Tampilan saja: 1000 -> 1.000. Nilai yang dikirim ke PHP tetap integer 1000.
String rupiahDigits(int amount) => amount.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

/// Memformat pemisah ribuan ketika mengetik, sambil menjaga posisi kursor.
/// Dipakai pada nominal transaksi, saldo awal, transfer, dan isian rupiah lain.
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();
  static final RegExp _nonDigits = RegExp(r'[^0-9]');

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(_nonDigits, '');
    if (digits.isEmpty) {
      return const TextEditingValue(
          text: '', selection: TextSelection.collapsed(offset: 0));
    }
    final formatted = digits.replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

    // Hitung digit sebelum kursor, supaya mengedit di tengah angka tetap nyaman.
    final oldCursor = newValue.selection.baseOffset;
    final safeCursor = oldCursor < 0
        ? newValue.text.length
        : oldCursor.clamp(0, newValue.text.length).toInt();
    final digitsBeforeCursor = newValue.text
        .substring(0, safeCursor)
        .replaceAll(_nonDigits, '')
        .length;
    var newCursor = formatted.length;
    if (digitsBeforeCursor == 0) {
      newCursor = 0;
    } else {
      var counted = 0;
      for (var i = 0; i < formatted.length; i++) {
        final character = formatted.codeUnitAt(i);
        if (character >= 48 && character <= 57) counted++;
        if (counted == digitsBeforeCursor) {
          newCursor = i + 1;
          break;
        }
      }
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newCursor),
    );
  }
}

int integerOf(Object? raw) => raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0;
String sqlDate(DateTime date) => '${date.year.toString().padLeft(4,'0')}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';
// Format sementara untuk menjaga Catatan di kolom description VARCHAR(240).
const entryNoteSeparator='\n[Catatan SAKUIN]\n';
String encodeDescription(PocketEntry entry) => entry.note.trim().isEmpty
    ? entry.title : '${entry.title}$entryNoteSeparator${entry.note.trim()}';

String dateText(DateTime d) {
  const month = ['Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
  return '${d.day} ${month[d.month - 1]} ${d.year}';
}
String monthText(DateTime d) {
  const month = ['Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
  return '${month[d.month - 1]} ${d.year}';
}
String makeId() => '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(10000)}';
String initials(String name) {
  final words = name.trim().split(RegExp(r'\s+'));
  if (words.isEmpty || words.first.isEmpty) return 'SK';
  return (words.first[0] + (words.length > 1 ? words.last[0] : '')).toUpperCase();
}

// ================================
// Bagian: models/pocket_models.dart
// ================================
class PocketAccount {
  PocketAccount({required this.id, required this.name, required this.opening, this.serverBalance});
  String id;
  String name;
  int opening;
  int? serverBalance;
  Map<String,dynamic> toJson() => {'id':id,'name':name,'opening':opening};
  factory PocketAccount.fromJson(Map<String,dynamic> j) => PocketAccount(id:j['id'] as String, name:j['name'] as String, opening:(j['opening'] as num).toInt());
}

// kind: income / expense / transfer / adjustment.  Adjustment dipakai
// untuk arus kas hutang-piutang, bukan dihitung sebagai pemasukan/pengeluaran.
class PocketEntry {
  PocketEntry({required this.id, required this.title, required this.category,
    required this.accountId, required this.amount, required this.kind,
    required this.time, this.destinationId='', this.note='', this.hasReceipt=false});
  String id, title, category, accountId, kind, destinationId, note;
  int amount;
  bool hasReceipt;
  DateTime time;
  Map<String,dynamic> toJson() => {'id':id,'title':title,'category':category,
    'accountId':accountId,'amount':amount,'kind':kind,'time':time.toIso8601String(),
    'destinationId':destinationId,'note':note,'hasReceipt':hasReceipt};
  factory PocketEntry.fromJson(Map<String,dynamic> j) => PocketEntry(
      id:j['id'] as String,title:j['title'] as String,category:j['category'] as String,
      accountId:j['accountId'] as String,amount:(j['amount'] as num).toInt(),
      kind:j['kind'] as String,time:DateTime.parse(j['time'] as String),
      destinationId:(j['destinationId'] ?? '') as String,note:(j['note'] ?? '') as String,hasReceipt:j['hasReceipt']==true);
}

class PocketDebt {
  PocketDebt({required this.id, required this.name, required this.total,
    required this.remaining, required this.isDebt, required this.accountId,
    required this.date, this.note=''});
  String id,name,accountId,note;
  int total,remaining;
  bool isDebt;
  DateTime date;
  Map<String,dynamic> toJson()=>{'id':id,'name':name,'total':total,'remaining':remaining,
    'isDebt':isDebt,'accountId':accountId,'date':date.toIso8601String(),'note':note};
  factory PocketDebt.fromJson(Map<String,dynamic> j) => PocketDebt(
      id:j['id'] as String,name:j['name'] as String,total:(j['total'] as num).toInt(),
      remaining:(j['remaining'] as num).toInt(),isDebt:j['isDebt'] as bool,
      accountId:j['accountId'] as String,date:DateTime.parse(j['date'] as String),
      note:(j['note']??'') as String);
}

class ScanSaveResult {
  const ScanSaveResult({required this.transactionId,required this.receiptSaved,this.uploadError});
  final int transactionId;
  final bool receiptSaved;
  final String? uploadError;
}

// ================================
// Bagian: pages/shell/sakuin_shell.dart
// ================================
class SakuinShell extends StatefulWidget {const SakuinShell({required this.store,super.key});final SakuinStore store;
@override State<SakuinShell> createState()=>_SakuinShellState();}
class _SakuinShellState extends State<SakuinShell> {
  int index=0;
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.store,builder:(context,_)=>Scaffold(
    body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:480),
      child:SafeArea(child:IndexedStack(index:index,children:[
        TransactionsPage(store:widget.store),AccountsPage(store:widget.store),
        RecapPage(store:widget.store),DebtPage(store:widget.store),SettingsPage(store:widget.store),
      ])))),
    bottomNavigationBar:SafeArea(top:false,child:Center(heightFactor:1,child:ConstrainedBox(
      constraints:const BoxConstraints(maxWidth:480),child:Container(
        padding:const EdgeInsets.fromLTRB(4,7,4,6),
        decoration:const BoxDecoration(color:kWhite,border:Border(top:BorderSide(color:kLine))),
        child:Row(children:[
          _tab('Transaksi',Icons.receipt_long_outlined,0),
          _tab('Rekening',Icons.account_balance_wallet_outlined,1),
          _tab('Rekap',Icons.bar_chart_outlined,2),
          _tab('Hutang Piutang',Icons.people_outline,3),
          _tab('Pengaturan',Icons.settings_outlined,4),
        ]))))),
  ));
  Widget _tab(String label,IconData icon,int idx)=>Expanded(child:InkWell(
    onTap:()=>setState(()=>index=idx),child:Column(mainAxisSize:MainAxisSize.min,children:[
      Container(height:29,width:40,decoration:BoxDecoration(color:index==idx?kBlueTint:Colors.transparent,
        borderRadius:BorderRadius.circular(14)),
        child:Icon(icon,color:index==idx?kInk:kMute,size:19)),
      const SizedBox(height:2),Text(tr(label),style:TextStyle(fontSize:9,color:index==idx?kInk:kMute,
        fontWeight:index==idx?FontWeight.w800:FontWeight.w400),maxLines:1),
    ])));
}

