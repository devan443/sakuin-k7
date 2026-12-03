part of 'main.dart';

// ================================
// Bagian: pages/settings/settings_page.dart
// ================================
class SettingsPage extends StatelessWidget {
  const SettingsPage({required this.store,super.key});
  final SakuinStore store;
  @override Widget build(BuildContext context)=>ListView(
      padding:const EdgeInsets.fromLTRB(16,4,16,28),children:[
    ScreenHeader(title:'Pengaturan',subtitle:'Akun dan preferensi aplikasi',store:store,horizontalPadding:0),
    InkWell(onTap:()=>_profile(context),child:SakuinCard(child:Row(children:[
      CircleAvatar(backgroundColor:kBlueDark,radius:23,
          child:Text(store.accountInitials,style:const TextStyle(color:kWhite,fontWeight:FontWeight.w800,fontSize:12))),
      const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(store.displayName,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:kText)),
        const SizedBox(height:2),Text(store.userEmail,style:const TextStyle(fontSize:9,color:kMute)),
        const CaptionText('Owner / Anggota workspace'),
      ])),const Icon(Icons.chevron_right,color:kMute,size:18),
    ]))),const SizedBox(height:17),
    Text(tr('Akun & Kolaborasi'),style:TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:store.darkMode?Colors.white:kBlueDark)),
    const SizedBox(height:8),SakuinCard(padding:4,child:Column(children:[
      _settingsRow(context,Icons.person_outline,'Profil & keamanan','Nama, email, dan akun',()=>_profile(context)),
      _settingsRow(context,Icons.groups_outlined,'Kelola Workspace',
          '${store.workspaceName} · ${store.roleLabel}',()=>openPage(context,WorkspacePage(store:store))),
      _settingsRow(context,Icons.group_add_outlined,'Undang Anggota','Undangan dan hak akses',
              ()=>openPage(context,WorkspacePage(store:store))),
      _settingsRow(context,Icons.lock_outline,'Ubah Kata Sandi','Keamanan akun MariaDB',()=>_password(context)),
    ])),const SizedBox(height:17),
    Text(tr('Preferensi Aplikasi'),style:TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:store.darkMode?Colors.white:kBlueDark)),
    const SizedBox(height:8),SakuinCard(padding:4,child:Column(children:[
      _settingsRow(context,Icons.palette_outlined,'Tema & Tampilan',store.darkMode?'Gelap · Navy Blue':'Soft Blue · Terang',()=>_theme(context)),
      _settingsRow(context,Icons.language_outlined,store.languageCode=='en'?'English':'Bahasa Indonesia','Bahasa aplikasi',()=>_language(context)),
      _settingsRow(context,Icons.tag_outlined,'Format Rupiah (IDR)',
          activeMoneyFormat=='suffix'?'1.000 IDR':activeMoneyFormat=='spaced'?'Rp 1.000':'Rp1.000',
              ()=>_numberFormat(context)),
      _settingsRow(context,Icons.notifications_none_outlined,'Pengaturan Notifikasi',
          store.budgetAlerts?'Pengingat anggaran aktif':'Pengingat anggaran nonaktif',
              ()=>_notificationSettings(context)),
      _settingsRow(context,Icons.storage_outlined,'Manajemen Data','Sinkronisasi dari MariaDB',
              ()=>_dataManagement(context)),
    ])),const SizedBox(height:14),PrimaryButton('Keluar',outline:true,onTap:store.logout),
    const SizedBox(height:13),const Center(child:CaptionText('SAKUIN K7 · UI final 2026')),
  ]);
  Widget _settingsRow(BuildContext context,IconData icon,String title,String subtitle,VoidCallback onTap)=>
      InkWell(onTap:onTap,child:Padding(padding:const EdgeInsets.symmetric(horizontal:9,vertical:11),child:Row(children:[
        Container(height:30,width:30,decoration:BoxDecoration(color:kGray,borderRadius:BorderRadius.circular(9)),
            child:Icon(icon,size:17,color:kInk)),const SizedBox(width:10),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(tr(title),style:const TextStyle(fontSize:11,fontWeight:FontWeight.w800,color:kText)),
          Text(tr(subtitle),style:const TextStyle(fontSize:9,color:kMute)),
        ])),const Icon(Icons.chevron_right,size:17,color:kMute),
      ])));

  // Dialog profil dan sandi memakai status proses agar request tidak terkirim ganda.
  Future<void> _profile(BuildContext context) async {
    final name=TextEditingController(text:store.displayName);
    bool saving=false;
    try {
      await showDialog<void>(context:context,builder:(dialog)=>StatefulBuilder(
          builder:(dialog,update)=>AlertDialog(
            title:const Text('Informasi Akun'),
            content:Column(mainAxisSize:MainAxisSize.min,children:[
              FlatField(label:'Nama lengkap',controller:name),const SizedBox(height:10),
              const FieldLabel('Email akun'),
              Text(store.userEmail,style:const TextStyle(fontSize:13)),
            ]),actions:[
            TextButton(onPressed:saving?null:()=>Navigator.pop(dialog),child:const Text('Batal')),
            TextButton(onPressed:saving?null:() async {
              final nama=name.text.trim();
              if(nama.length<2 || nama.length>120){
                notice(dialog,'Nama lengkap harus 2–120 karakter.');return;
              }
              if(nama==store.displayName.trim()){
                Navigator.pop(dialog);
                if(context.mounted)notice(context,'Nama akun tidak berubah.');
                return;
              }
              update(()=>saving=true);
              try {
                await store.updateProfile(nama);
                if(dialog.mounted)Navigator.pop(dialog);
                if(context.mounted)notice(context,'Nama akun berhasil disimpan.');
              } catch(e){
                if(dialog.mounted)notice(dialog,'Gagal menyimpan profil: $e');
              } finally {
                if(dialog.mounted)update(()=>saving=false);
              }
            },child:Text(saving?'Menyimpan...':'Simpan')),
          ],
          )));
    } finally {
      name.dispose();
    }
  }

  Future<void> _password(BuildContext context) async {
    final old=TextEditingController(),fresh=TextEditingController(),confirm=TextEditingController();
    bool saving=false;
    try {
      await showDialog<void>(context:context,builder:(dialog)=>StatefulBuilder(
          builder:(dialog,update)=>AlertDialog(title:const Text('Ubah Kata Sandi'),
              content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,
                  crossAxisAlignment:CrossAxisAlignment.start,children:[
                    const FieldLabel('Kata sandi saat ini'),
                    TextField(controller:old,obscureText:true,enabled:!saving),
                    const SizedBox(height:10),const FieldLabel('Kata sandi baru (min. 8 karakter)'),
                    TextField(controller:fresh,obscureText:true,enabled:!saving),
                    const SizedBox(height:10),const FieldLabel('Konfirmasi kata sandi baru'),
                    TextField(controller:confirm,obscureText:true,enabled:!saving),
                  ])),actions:[
                TextButton(onPressed:saving?null:()=>Navigator.pop(dialog),child:const Text('Batal')),
                TextButton(onPressed:saving?null:() async {
                  if(old.text.isEmpty){
                    notice(dialog,'Isi kata sandi saat ini terlebih dahulu.');return;
                  }
                  if(fresh.text.length<8 || fresh.text.length>200){
                    notice(dialog,'Kata sandi baru harus 8–200 karakter.');return;
                  }
                  if(fresh.text==old.text){
                    notice(dialog,'Kata sandi baru harus berbeda dari kata sandi lama.');return;
                  }
                  if(fresh.text!=confirm.text){
                    notice(dialog,'Konfirmasi kata sandi baru belum sama.');return;
                  }
                  update(()=>saving=true);
                  try {
                    await store.changePassword(old.text,fresh.text);
                    if(dialog.mounted)Navigator.pop(dialog);
                    if(context.mounted)notice(context,'Kata sandi akun berhasil diganti.');
                  } catch(e){
                    if(dialog.mounted)notice(dialog,'Gagal mengubah kata sandi: $e');
                  } finally {
                    if(dialog.mounted)update(()=>saving=false);
                  }
                },child:Text(saving?'Menyimpan...':'Simpan')),
              ])));
    } finally {
      old.dispose();fresh.dispose();confirm.dispose();
    }
  }
  void _theme(BuildContext context) {
    showDialog<void>(context:context,builder:(dialog)=>AlertDialog(
      title:const Text('Tema SAKUIN'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        RadioListTile<bool>(title:const Text('Soft Blue (terang)'),value:false,
            groupValue:store.darkMode,onChanged:(v) async {
              if(v==null)return;
              await store.setDarkMode(v);
              if(dialog.mounted)Navigator.pop(dialog);
            }),
        RadioListTile<bool>(title:const Text('Navy (gelap)'),value:true,
            groupValue:store.darkMode,onChanged:(v) async {
              if(v==null)return;
              await store.setDarkMode(v);
              if(dialog.mounted)Navigator.pop(dialog);
            }),
        const CaptionText('Mode gelap menggunakan tema Material; beberapa kartu khas Soft Blue tetap memakai warna desain kelompok.'),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const Text('Tutup'))],
    ));
  }
  void _language(BuildContext context) {
    showDialog<void>(context:context,builder:(dialog)=>AlertDialog(
      title:const Text('Bahasa Aplikasi'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        RadioListTile<String>(title:const Text('Bahasa Indonesia'),value:'id',
            groupValue:store.languageCode,onChanged:(v) async {
              if(v==null)return;
              await store.setLanguage(v);
              if(dialog.mounted)Navigator.pop(dialog);
            }),
        RadioListTile<String>(title:const Text('English'),value:'en',
            groupValue:store.languageCode,onChanged:(v) async {
              if(v==null)return;
              await store.setLanguage(v);
              if(dialog.mounted)Navigator.pop(dialog);
            }),
        const CaptionText('Terjemahan awal mencakup menu dan label utama. Teks fitur tertentu masih berbahasa Indonesia.'),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const Text('Tutup'))],
    ));
  }
  void _numberFormat(BuildContext context) {
    showDialog<void>(context:context,builder:(dialog)=>AlertDialog(
        title:const Text('Format Angka Rupiah'),
        content:Column(mainAxisSize:MainAxisSize.min,children:[
          for(final item in [
            ('prefix','Rp1.000'),('spaced','Rp 1.000'),('suffix','1.000 IDR')
          ]) RadioListTile<String>(title:Text(item.$2,style:const TextStyle(fontSize:13)),
              value:item.$1,groupValue:activeMoneyFormat,contentPadding:EdgeInsets.zero,
              onChanged:(v) async {
                if(v==null)return;
                await store.setMoneyFormat(v);
                if(dialog.mounted)Navigator.pop(dialog);
              }),
          const CaptionText('Hanya tampilan. Angka di database tidak diubah.'),
        ]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const Text('Tutup'))]));
  }
  void _notificationSettings(BuildContext context) {
    showDialog<void>(context:context,builder:(dialog)=>AlertDialog(
        title:const Text('Preferensi Notifikasi'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      StatefulBuilder(builder:(dialog,update)=>SwitchListTile(
          contentPadding:EdgeInsets.zero,title:const Text('Pengingat anggaran',style:TextStyle(fontSize:13)),
          subtitle:const Text('Tampilkan pengingat pada dashboard',style:TextStyle(fontSize:11)),
          value:store.budgetAlerts,onChanged:(enabled) async {
        await store.setBudgetAlerts(enabled);
        if(dialog.mounted)update((){});
      })),
      const CaptionText('Pengingat ini bekerja di dalam aplikasi, bukan notifikasi push.'),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const Text('Selesai'))]));
  }
  void _dataManagement(BuildContext context) {
    bool syncing=false;
    showDialog<void>(context:context,builder:(dialog)=>StatefulBuilder(
        builder:(dialog,update)=>AlertDialog(
            title:const Text('Manajemen Data'),content:Column(mainAxisSize:MainAxisSize.min,
            crossAxisAlignment:CrossAxisAlignment.start,children:[
              const Text('Sumber data: MariaDB lokal (XAMPP)',style:TextStyle(fontSize:12)),
              const SizedBox(height:10),
              Text('Workspace: ${store.workspaceName}',style:const TextStyle(fontSize:12)),
              Text('Rekening: ${store.accounts.length}',style:const TextStyle(fontSize:12)),
              Text('Riwayat transaksi/transfer termuat: ${store.entries.length}',style:const TextStyle(fontSize:12)),
              Text('Hutang/piutang: ${store.debts.length}',style:const TextStyle(fontSize:12)),
              const SizedBox(height:10),
              const CaptionText('Sinkronisasi ulang tidak menghapus atau mereset data.'),
            ]),actions:[TextButton(onPressed:syncing?null:()=>Navigator.pop(dialog),child:const Text('Tutup')),
          TextButton(onPressed:syncing?null:() async {
            update(()=>syncing=true);
            try {
              await store.refreshFinance();
              if(dialog.mounted)Navigator.pop(dialog);
              if(context.mounted)notice(context,'Data berhasil dimuat ulang dari MariaDB.');
            }catch(e){
              if(dialog.mounted)notice(dialog,'Sinkronisasi gagal: $e');
            }finally{
              if(dialog.mounted)update(()=>syncing=false);
            }
          },child:Text(syncing?'Memuat...':'Muat Ulang'))])));
  }
}