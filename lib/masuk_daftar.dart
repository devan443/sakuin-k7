part of 'main.dart';

// ================================
// Bagian: pages/auth/welcome_page.dart
// ================================
class WelcomePage extends StatelessWidget {
  const WelcomePage({required this.onBegin,super.key});final VoidCallback onBegin;
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(
      child:Stack(children:[
        Positioned(top:-80,right:-100,child:Container(width:280,height:280,decoration:
        const BoxDecoration(color:Color(0xFFDCEBFF),shape:BoxShape.circle))),
        Positioned(bottom:-100,left:-145,child:Container(width:310,height:310,decoration:
        const BoxDecoration(color:Color(0xFFE0ECFC),shape:BoxShape.circle))),
        Padding(padding:const EdgeInsets.fromLTRB(24,24,24,30),child:Column(children:[
          const Spacer(flex:5),const WalletMark(size:98),const SizedBox(height:21),
          const Text('SAKUIN',style:TextStyle(fontSize:29,color:kBlueDark,fontWeight:FontWeight.w900)),
          const SizedBox(height:8),const Text('Kelola Keuangan Jadi Lebih Mudah',
              textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:kMute)),
          const Spacer(flex:5),PrimaryButton('Mulai Sekarang  ›',onTap:onBegin),
        ]))])));
}

// ================================
// Bagian: pages/auth/auth_page.dart
// ================================
class AuthPage extends StatefulWidget {const AuthPage({required this.store,super.key});final SakuinStore store;
@override State<AuthPage> createState()=>_AuthPageState();}
class _AuthPageState extends State<AuthPage> {
  bool registering=false,hidden=true,busy=false;
  static final RegExp _emailValid = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  final email=TextEditingController(),password=TextEditingController(),name=TextEditingController();
  @override void dispose(){email.dispose();password.dispose();name.dispose();super.dispose();}
  Future<void> submit() async {
    if(busy)return;
    final alamatEmail=email.text.trim();
    final namaLengkap=name.text.trim();
    if(registering && (namaLengkap.length<2 || namaLengkap.length>120)) {
      notice(context,'Nama lengkap harus 2–120 karakter.');
      return;
    }
    if(!_emailValid.hasMatch(alamatEmail)) {
      notice(context,'Masukkan alamat email yang valid, contoh: nama@email.com.');
      return;
    }
    if(password.text.length<8) {
      notice(context,'Kata sandi harus minimal 8 karakter.');
      return;
    }
    setState(()=>busy=true);
    try {
      if(registering){
        await widget.store.register(namaLengkap,alamatEmail,password.text);
      }else{
        await widget.store.login(alamatEmail,password.text);
      }
    } on SakuinApiException catch(e){
      if(mounted)notice(context,e.message);
    } catch(_){
      if(mounted)notice(context,'Tidak dapat menghubungi server. Periksa Apache dan koneksi lokal.');
    } finally {
      if(mounted)setState(()=>busy=false);
    }
  }
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:LayoutBuilder(
      builder:(context,c)=>SingleChildScrollView(child:ConstrainedBox(
          constraints:BoxConstraints(minHeight:c.maxHeight),child:Center(child:ConstrainedBox(
          constraints:const BoxConstraints(maxWidth:460),child:Padding(
          padding:const EdgeInsets.fromLTRB(24,35,24,20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const WalletMark(size:48),const SizedBox(height:16),
        Text(registering?'Buat Akun Sakuin':'Selamat datang di Sakuin',
            style:const TextStyle(fontSize:23,fontWeight:FontWeight.w900,color:kBlueDark)),
        const SizedBox(height:5),Text(registering?'Daftar untuk mulai mengelola uangmu dengan lebih mudah.':
        'Masuk untuk mengelola keuanganmu dengan lebih mudah.',
            style:const TextStyle(fontSize:11,color:kMute)),
        const SizedBox(height:18),Center(child:Container(
            height:135,width:225,decoration:BoxDecoration(color:const Color(0xFFE4EFFD),borderRadius:BorderRadius.circular(90)),
            child:Stack(alignment:Alignment.center,children:[
              const Icon(Icons.account_balance_wallet_rounded,size:72,color:kBlueDark),
              Positioned(right:25,top:10,child:Text('💵',style:TextStyle(fontSize:40))),
              Positioned(left:16,bottom:19,child:Icon(Icons.circle,color:kInk,size:12)),
            ]))),
        const SizedBox(height:18),
        Text(registering?'Daftar akun baru':'Masuk ke akun',style:const TextStyle(fontSize:14,fontWeight:FontWeight.w800)),
        const SizedBox(height:12),
        if(registering)...[FlatField(label:'Nama lengkap',controller:name,hint:'Nama lengkap'),const SizedBox(height:12)],
        FlatField(label:'Email',controller:email,hint:'demo@sakuin.app'),
        const SizedBox(height:12),const FieldLabel('Kata Sandi'),
        TextField(controller:password,obscureText:hidden,
            style:const TextStyle(fontSize:13),decoration:InputDecoration(
                prefixIcon:const Icon(Icons.lock_outline,size:18,color:kInk),hintText:'Minimal 8 karakter',
                suffixIcon:IconButton(onPressed:()=>setState(()=>hidden=!hidden),
                    icon:Icon(hidden?Icons.visibility_off_outlined:Icons.visibility_outlined,size:19)))),
        if(!registering)Align(alignment:Alignment.centerRight,
            child:TextButton(onPressed:()=>notice(context,'Pemulihan kata sandi memerlukan endpoint backend.'),
                child:const Text('Lupa kata sandi?',style:TextStyle(color:kInk,fontSize:11)))),
        const SizedBox(height:13),PrimaryButton(busy?'Memproses...':(registering?'Daftar':'Masuk'),onTap:busy?null:submit),
        const SizedBox(height:15),Center(child:Wrap(alignment:WrapAlignment.center,children:[
          Text(registering?'Sudah punya akun?  ':'Belum punya akun?  ',
              style:const TextStyle(fontSize:11,color:kMute)),
          InkWell(onTap:busy?null:()=>setState(()=>registering=!registering),
              child:Text(registering?'Masuk':'Daftar sekarang',
                  style:const TextStyle(fontSize:11,color:kInk,fontWeight:FontWeight.w800)))])),
        const SizedBox(height:16),const Center(child:Text('Mode demonstrasi: login tetap menggunakan server PHP/MariaDB.',
            textAlign:TextAlign.center,style:TextStyle(color:kMute,fontSize:9))),
      ])))))))));
}

