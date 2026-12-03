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
        child:LText(store.accountInitials,style:const TextStyle(color:kWhite,fontWeight:FontWeight.w800,fontSize:12))),
      const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(store.displayName,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:kText)),
        const SizedBox(height:2),Text(store.userEmail,style:const TextStyle(fontSize:9,color:kMute)),
        LText('Workspace aktif: ${store.roleLabel}',style:const TextStyle(fontSize:10,color:kMute)),
      ])),const Icon(Icons.chevron_right,color:kMute,size:18),
    ]))),const SizedBox(height:17),
    LText(tr('Akun & Kolaborasi'),style:TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:store.darkMode?Colors.white:kBlueDark)),
    const SizedBox(height:8),SakuinCard(padding:4,child:Column(children:[
      _settingsRow(context,Icons.person_outline,'Profil & keamanan','Nama, email, dan akun',()=>_profile(context)),
      _settingsRow(context,Icons.groups_outlined,'Kelola Workspace',
        '${store.workspaceName} · ${store.roleLabel}',()=>openPage(context,WorkspacePage(store:store))),
      if(store.canManageMembers)_settingsRow(context,Icons.group_add_outlined,'Undang Anggota','Undangan dan hak akses',
        ()=>openPage(context,WorkspacePage(store:store))),
      _settingsRow(context,Icons.lock_outline,'Ubah Kata Sandi','Keamanan akun MariaDB',()=>_password(context)),
    ])),const SizedBox(height:17),
    LText(tr('Preferensi Aplikasi'),style:TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:store.darkMode?Colors.white:kBlueDark)),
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
        LText(tr(title),style:const TextStyle(fontSize:11,fontWeight:FontWeight.w800,color:kText)),
        LText(tr(subtitle),style:const TextStyle(fontSize:9,color:kMute)),
      ])),const Icon(Icons.chevron_right,size:17,color:kMute),
    ])));

  Future<void> _profile(BuildContext context) async {
    final name=TextEditingController(text:store.displayName);
    await showDialog<void>(context:context,builder:(dialog)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
      title:const LText('Informasi Akun'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        FlatField(label:'Nama lengkap',controller:name),const SizedBox(height:10),
        const FieldLabel('Email akun'),Text(store.userEmail,style:const TextStyle(fontSize:13)),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const LText('Batal')),
        TextButton(onPressed:() async {
          if(name.text.trim().length<2){notice(dialog,'Nama minimal 2 karakter.');return;}
          try {
            await store.updateProfile(name.text);
            if(dialog.mounted)Navigator.pop(dialog);
            if(context.mounted)notice(context,'Nama akun berhasil disimpan ke MariaDB.');
          } catch(e){if(dialog.mounted)notice(dialog,'Gagal menyimpan profil: $e');}
        },child:const LText('Simpan')),
      ]));
  }
  Future<void> _password(BuildContext context) async {
    final old=TextEditingController(),fresh=TextEditingController(),confirm=TextEditingController();
    bool busy=false;
    await showDialog<void>(context:context,builder:(dialog)=>StatefulBuilder(
      builder:(dialog,setDialog)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),title:const LText('Ubah Kata Sandi'),
        content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,
          crossAxisAlignment:CrossAxisAlignment.start,children:[
          const FieldLabel('Kata sandi saat ini'),TextField(controller:old,obscureText:true),
          const SizedBox(height:10),const FieldLabel('Kata sandi baru (min. 8 karakter)'),
          TextField(controller:fresh,obscureText:true),
          const SizedBox(height:10),const FieldLabel('Konfirmasi kata sandi baru'),
          TextField(controller:confirm,obscureText:true),
        ])),actions:[
          TextButton(onPressed:busy?null:()=>Navigator.pop(dialog),child:const LText('Batal')),
          TextButton(onPressed:busy?null:() async {
            if(fresh.text.length<8 || fresh.text!=confirm.text) {
              notice(dialog,'Kata sandi minimal 8 karakter dan konfirmasi harus sama.');return;
            }
            setDialog(()=>busy=true);
            try {
              await store.changePassword(old.text,fresh.text);
              if(dialog.mounted)Navigator.pop(dialog);
              if(context.mounted)notice(context,'Kata sandi akun berhasil diganti.');
            } catch(e){if(dialog.mounted)notice(dialog,'Gagal mengubah kata sandi: $e');}
            finally {if(dialog.mounted)setDialog(()=>busy=false);}
          },child:const LText('Simpan')),
        ])));
  }
  void _theme(BuildContext context) {
    showDialog<void>(context:context,builder:(dialog)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
      title:const LText('Tema SAKUIN'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        RadioListTile<bool>(title:const LText('Soft Blue (terang)'),value:false,
          groupValue:store.darkMode,onChanged:(v) async {
            if(v==null)return;
            if(dialog.mounted)Navigator.pop(dialog);
            await store.setDarkMode(v);
          }),
        RadioListTile<bool>(title:const LText('Navy (gelap)'),value:true,
          groupValue:store.darkMode,onChanged:(v) async {
            if(v==null)return;
            if(dialog.mounted)Navigator.pop(dialog);
            await store.setDarkMode(v);
          }),
        const CaptionText('Mode gelap menggunakan tema Material; beberapa kartu khas Soft Blue tetap memakai warna desain kelompok.'),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const LText('Tutup'))],
    ));
  }
  void _language(BuildContext context) {
    showDialog<void>(context:context,builder:(dialog)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
      title:const LText('Bahasa Aplikasi'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        RadioListTile<String>(title:const LText('Bahasa Indonesia'),value:'id',
          groupValue:store.languageCode,onChanged:(v) async {
            if(v==null)return;
            if(dialog.mounted)Navigator.pop(dialog);
            await store.setLanguage(v);
          }),
        RadioListTile<String>(title:const LText('English'),value:'en',
          groupValue:store.languageCode,onChanged:(v) async {
            if(v==null)return;
            if(dialog.mounted)Navigator.pop(dialog);
            await store.setLanguage(v);
          }),
        const CaptionText('Bahasa antarmuka mengikuti pilihan. Nama, catatan, dan nominal tetap sesuai data tersimpan.'),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const LText('Tutup'))],
    ));
  }
  void _numberFormat(BuildContext context) {
    showDialog<void>(context:context,builder:(dialog)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
      title:const LText('Format Angka Rupiah'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        for(final item in [
          ('prefix','Rp1.000'),('spaced','Rp 1.000'),('suffix','1.000 IDR')
        ]) RadioListTile<String>(title:LText(item.$2,style:const TextStyle(fontSize:13)),
            value:item.$1,groupValue:activeMoneyFormat,contentPadding:EdgeInsets.zero,
            onChanged:(v) async {
              if(v==null)return;
              await store.setMoneyFormat(v);
              if(dialog.mounted)Navigator.pop(dialog);
            }),
        const CaptionText('Hanya tampilan. Angka di database tidak diubah.'),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const LText('Tutup'))]));
  }
  void _notificationSettings(BuildContext context) {
    showDialog<void>(context:context,builder:(dialog)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
      title:const LText('Preferensi Notifikasi'),content:Column(mainAxisSize:MainAxisSize.min,children:[
        StatefulBuilder(builder:(dialog,update)=>SwitchListTile(
          contentPadding:EdgeInsets.zero,title:const LText('Pengingat anggaran',style:TextStyle(fontSize:13)),
          subtitle:const LText('Tampilkan pengingat pada dashboard',style:TextStyle(fontSize:11)),
          value:store.budgetAlerts,onChanged:(enabled) async {
            await store.setBudgetAlerts(enabled);
            if(dialog.mounted)update((){});
          })),
        const CaptionText('Pengingat ini bekerja di dalam aplikasi, bukan notifikasi push.'),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const LText('Selesai'))]));
  }
  void _dataManagement(BuildContext context) {
    showDialog<void>(context:context,builder:(dialog)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
      title:const LText('Manajemen Data'),content:Column(mainAxisSize:MainAxisSize.min,
        crossAxisAlignment:CrossAxisAlignment.start,children:[
        const LText('Sumber data: MariaDB lokal (XAMPP)',style:TextStyle(fontSize:12)),
        const SizedBox(height:10),
        LText('Workspace: ${store.workspaceName}',style:const TextStyle(fontSize:12)),
        LText('Rekening: ${store.accounts.length}',style:const TextStyle(fontSize:12)),
        LText('Riwayat transaksi/transfer termuat: ${store.entries.length}',style:const TextStyle(fontSize:12)),
        LText('Hutang/piutang: ${store.debts.length}',style:const TextStyle(fontSize:12)),
        const SizedBox(height:10),
        const CaptionText('Sinkronisasi ulang tidak menghapus atau mereset data.'),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const LText('Tutup')),
        TextButton(onPressed:() async {
          try {
            await store.refreshFinance();
            if(dialog.mounted)Navigator.pop(dialog);
            if(context.mounted)notice(context,'Data berhasil dimuat ulang dari MariaDB.');
          }catch(e){if(dialog.mounted)notice(dialog,'Sinkronisasi gagal: $e');}
        },child:const LText('Muat Ulang'))]));
  }
}

