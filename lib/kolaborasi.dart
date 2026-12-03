part of 'main.dart';


class WorkspacePage extends StatefulWidget {
  const WorkspacePage({required this.store,super.key});
  final SakuinStore store;
  @override State<WorkspacePage> createState()=>_WorkspacePageState();
}
class _WorkspacePageState extends State<WorkspacePage> {
  SakuinStore get store=>widget.store;
  bool busy=false;
  String _roleText(Object? role){
    switch('$role'.toLowerCase()){
      case 'owner':return 'Owner';
      case 'editor':return 'Editor';
      case 'viewer':return 'Viewer';
      default:return '$role';
    }
  }
  String _inviteStatus(Object? status){
    switch('$status'.toLowerCase()){
      case 'pending':return 'Menunggu';
      case 'accepted':return 'Diterima';
      case 'rejected':return 'Ditolak';
      case 'expired':return 'Kedaluwarsa';
      default:return '$status';
    }
  }
  @override void initState() {super.initState(); _refresh();}
  Future<void> _refresh() async {
    try {await store.refreshWorkspaces();}
    catch(e){if(mounted)notice(context,'Gagal memuat workspace: $e');}
  }
  Future<void> _createWorkspace() async {
    final name=TextEditingController();
    bool saving=false;
    try {
      await showDialog<void>(context:context,builder:(dialog)=>StatefulBuilder(
          builder:(dialog,update)=>AlertDialog(
            title:const Text('Buat Workspace'),
            content:FlatField(label:'Nama workspace',controller:name,hint:'Contoh: Kas Organisasi'),
            actions:[
              TextButton(onPressed:saving?null:()=>Navigator.pop(dialog),child:const Text('Batal')),
              TextButton(onPressed:saving?null:() async {
                final nama=name.text.trim();
                if(nama.length<3 || nama.length>140){
                  notice(dialog,'Nama workspace harus 3–140 karakter.');return;
                }
                update(()=>saving=true);
                try {
                  await store.createWorkspace(nama);
                  if(dialog.mounted)Navigator.pop(dialog);
                  if(mounted)notice(context,'Workspace baru dibuat dan diaktifkan.');
                }catch(e){
                  if(dialog.mounted)notice(dialog,'Gagal membuat workspace: $e');
                }finally{
                  if(dialog.mounted)update(()=>saving=false);
                }
              },child:Text(saving?'Membuat...':'Buat')),
            ],
          )));
    } finally {
      name.dispose();
    }
  }

  Future<void> _invite(BuildContext context) async {
    if(store.workspaceRole!='owner') {
      notice(context,'Hanya Owner yang dapat mengundang anggota.');return;
    }
    final email=TextEditingController();
    final emailPattern=RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
    String role='editor';
    bool sending=false;
    try {
      await showDialog<void>(context:context,builder:(dialog)=>StatefulBuilder(
          builder:(dialog,update)=>AlertDialog(
            title:const Text('Undang Anggota'),
            content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,
                crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text('Workspace: ${store.workspaceName}',style:const TextStyle(fontSize:12)),
                  const SizedBox(height:12),
                  FlatField(label:'Email penerima',controller:email,hint:'anggota@email.com'),
                  const SizedBox(height:10),const FieldLabel('Hak akses'),
                  DropdownButtonFormField<String>(initialValue:role,items:const [
                    DropdownMenuItem(value:'editor',child:Text('Editor — dapat mencatat transaksi')),
                    DropdownMenuItem(value:'viewer',child:Text('Viewer — hanya membaca')),
                  ],onChanged:sending?null:(v){if(v!=null)update(()=>role=v);}),
                  const SizedBox(height:8),
                  const CaptionText('Penerima dapat mendaftar SAKUIN dengan email yang diundang. Pengiriman email memerlukan konfigurasi SMTP backend.'),
                ])),actions:[
            TextButton(onPressed:sending?null:()=>Navigator.pop(dialog),child:const Text('Batal')),
            TextButton(onPressed:sending?null:() async {
              final tujuan=email.text.trim().toLowerCase();
              if(!emailPattern.hasMatch(tujuan)){
                notice(dialog,'Masukkan email penerima yang valid.');return;
              }
              if(tujuan==store.userEmail.trim().toLowerCase()){
                notice(dialog,'Tidak dapat mengundang akun sendiri.');return;
              }
              update(()=>sending=true);
              try {
                final result=await store.inviteMember(tujuan,role);
                if(dialog.mounted)Navigator.pop(dialog);
                if(mounted)notice(context,result['email_sent']==true
                    ? 'Undangan berhasil dikirim melalui email.'
                    : 'Undangan tersimpan, tetapi email belum terkirim: ${result['email_status']??'SMTP belum siap'}');
              }catch(e){
                if(dialog.mounted)notice(dialog,'Gagal mengundang anggota: $e');
              }finally{
                if(dialog.mounted)update(()=>sending=false);
              }
            },child:Text(sending?'Mengirim...':'Kirim')),
          ],
          )));
    } finally {
      email.dispose();
    }
  }
  Future<void> _updateRole(Map<String,dynamic> member,String role) async {
    if(busy)return;
    if(!store.canManageMembers){notice(context,'Hanya Owner yang dapat mengelola anggota.');return;}
    setState(()=>busy=true);
    try {
      await store.changeMemberRole(integerOf(member['id']),role);
      if(mounted)notice(context,'Akses anggota berhasil diperbarui.');
    }catch(e){
      if(mounted)notice(context,'Gagal mengubah akses: $e');
    }finally{
      if(mounted)setState(()=>busy=false);
    }
  }
  Future<void> _answer(Map<String,dynamic> invitation,bool accept) async {
    if(busy)return;
    setState(()=>busy=true);
    try {
      await store.answerInvite(integerOf(invitation['id']),accept);
      if(mounted)notice(context,accept
          ? 'Undangan diterima. Pilih workspace baru untuk mengaktifkannya.'
          : 'Undangan ditolak.');
    }catch(e){
      if(mounted)notice(context,'Gagal memproses undangan: $e');
    }finally{
      if(mounted)setState(()=>busy=false);
    }
  }
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Column(children:[
    ScreenHeader(title:'Workspace & Kolaborasi',subtitle:'Bagikan akses kepada anggota',back:true),
    Expanded(child:AnimatedBuilder(animation:store,builder:(context,_)=>ListView(
        padding:const EdgeInsets.fromLTRB(16,7,16,20),children:[
      FinanceHero(label:'WORKSPACE AKTIF',value:store.workspaceName,
          detail:'${store.members.length} anggota · ${store.roleLabel}',icon:Icons.groups_outlined),const SizedBox(height:15),
      Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
        const Text('Daftar Workspace',style:TextStyle(fontSize:14,fontWeight:FontWeight.w800)),
        TextButton(onPressed:busy?null:_createWorkspace,child:const Text('+ Baru',style:TextStyle(color:kInk))),
      ]),
      ...store.workspaces.map((ws)=>Padding(padding:const EdgeInsets.only(bottom:7),
          child:InkWell(onTap:integerOf(ws['id'])==store.activeWorkspaceId?null:() async {
            try{await store.switchWorkspace(ws);
            if(mounted)notice(context,'Beralih ke ${ws['name']} berhasil.');
            }catch(e){if(mounted)notice(context,'Gagal berpindah workspace: $e');}
          },child:SakuinCard(color:kWhite,border:true,child:Row(children:[
            Icon(integerOf(ws['id'])==store.activeWorkspaceId?Icons.check_circle:Icons.circle_outlined,
                color:kInk,size:19),const SizedBox(width:8),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('${ws['name']}',style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
              Text(_roleText(ws['role']),style:const TextStyle(fontSize:10,color:kMute)),
            ])),if(integerOf(ws['id'])!=store.activeWorkspaceId)const Icon(Icons.chevron_right,size:18),
          ]))))),
      if(store.pendingInvites.isNotEmpty)...[
        const SizedBox(height:10),const Text('Undangan untuk Anda',style:TextStyle(fontSize:14,fontWeight:FontWeight.w800)),
        const SizedBox(height:8),
        ...store.pendingInvites.map((inv)=>SakuinCard(color:kWhite,border:true,child:Column(
            crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${inv['workspace_name']} · ${_roleText(inv['role'])}',style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
          Row(children:[TextButton(onPressed:busy?null:()=>_answer(inv,true),child:const Text('Terima')),
            TextButton(onPressed:busy?null:()=>_answer(inv,false),child:const Text('Tolak'))]),
        ]))),
      ],
      const SizedBox(height:16),
      const Text('Anggota Workspace',style:TextStyle(fontSize:14,fontWeight:FontWeight.w800)),
      const SizedBox(height:9),
      if(store.members.isEmpty)const CaptionText('Belum ada data anggota.'),
      ...store.members.map((member)=>Padding(padding:const EdgeInsets.only(bottom:7),
          child:SakuinCard(color:kWhite,border:true,child:Row(children:[
            CircleAvatar(radius:17,backgroundColor:kGray,child:Text(initials('${member['name']}'),
                style:const TextStyle(fontSize:10,color:kInk))),
            const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('${member['name']}${integerOf(member['id'])==store.currentUserId?' (Anda)':''}',
                  style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
              Text('${member['email']}',style:const TextStyle(fontSize:10,color:kMute)),
            ])),
            if(store.workspaceRole=='owner' && '${member['role']}'!='owner')
              PopupMenuButton<String>(enabled:!busy,tooltip:'Ubah hak akses',onSelected:(r)=>_updateRole(member,r),
                  itemBuilder:(_)=>const [
                    PopupMenuItem(value:'editor',child:Text('Editor')),
                    PopupMenuItem(value:'viewer',child:Text('Viewer')),
                    PopupMenuItem(value:'remove',child:Text('Hapus anggota')),
                  ],child:Row(mainAxisSize:MainAxisSize.min,children:[
                    Text(_roleText(member['role']),style:const TextStyle(fontSize:11,color:kInk)),
                    const Icon(Icons.keyboard_arrow_down,size:17,color:kInk),
                  ]))
            else Text(_roleText(member['role']),style:const TextStyle(fontSize:11,color:kMute)),
          ])))),
      const SizedBox(height:10),
      if(store.workspaceRole=='owner')PrimaryButton('+ Undang Anggota',onTap:busy?null:()=>_invite(context)),
      if(store.invites.isNotEmpty)...[
        const SizedBox(height:15),const Text('Riwayat undangan',style:TextStyle(fontSize:13,fontWeight:FontWeight.w800)),
        ...store.invites.map((inv)=>Padding(padding:const EdgeInsets.only(top:6),
            child:Text('${inv['email']} · ${_roleText(inv['role'])} · ${_inviteStatus(inv['status'])}',
                style:const TextStyle(fontSize:11,color:kMute)))),
      ],
      const SizedBox(height:15),
      SakuinCard(color:kWhite,border:true,child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Pengaturan Akses',style:TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
        SizedBox(height:8),CaptionText('Owner — Kelola anggota dan transaksi.'),
        CaptionText('Editor — Tambah dan edit transaksi.'),
        CaptionText('Viewer — Hanya melihat data.'),
      ])),
    ]))),
  ])));
}

