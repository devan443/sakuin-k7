part of 'main.dart';


class AccountsPage extends StatefulWidget {
  const AccountsPage({required this.store,super.key});final SakuinStore store;
  @override State<AccountsPage> createState()=>_AccountsPageState();
}
class _AccountsPageState extends State<AccountsPage> {
  String from='',to='';
  final amount=TextEditingController(),fee=TextEditingController(text:'0');
  bool sending=false;
  @override void initState(){super.initState();_repairSelection();}
  @override void dispose(){amount.dispose();fee.dispose();super.dispose();}
  void _repairSelection(){
    final a=widget.store.accounts;
    if(a.isEmpty){from='';to='';return;}
    if(!a.any((e)=>e.id==from))from=a.first.id;
    if(!a.any((e)=>e.id==to)||to==from)to=a.where((e)=>e.id!=from).firstOrNull?.id??from;
  }
  Future<void> addAccount()async {
    if(!widget.store.canEdit){notice(context,'Viewer tidak dapat menambah rekening.');return;}
    final name=TextEditingController(),opening=TextEditingController(text:'0');
    await showDialog<void>(context:context,builder:(d)=>ManagedDialogControllers(controllers:[name,opening],child:AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15)),
        title:const LText('Tambah Rekening'),content:Column(mainAxisSize:MainAxisSize.min,children:[
          FlatField(label:'Nama rekening',controller:name,hint:'Contoh: BNI'),
          const SizedBox(height:12),FlatField(label:'Saldo awal',controller:opening,numeric:true,hint:'Rp0'),
          const SizedBox(height:7),const CaptionText('Saldo awal menambah total saldo, bukan pemasukan transaksi.'),
        ]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const LText('Batal')),
          TextButton(onPressed:() async {
            if(name.text.trim().isEmpty){notice(d,'Isi nama rekening.');return;}
            if(widget.store.accounts.any((a)=>a.name.toLowerCase()==name.text.trim().toLowerCase())){
              notice(d,'Rekening dengan nama tersebut sudah ada.');return;
            }
            try {await widget.store.addAccount(name.text.trim(),amountOf(opening.text));
            if(d.mounted)Navigator.pop(d);
            } catch(e){if(d.mounted)notice(d,'Gagal menambah rekening: $e');}
          },child:const LText('Simpan'))])));
  }
  Future<void> _editAccount(PocketAccount acc)async{
    if(!widget.store.canEdit){
      await showDialog<void>(context:context,builder:(dialog)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
          title:LText(acc.name),content:LText('Saldo: ${money(widget.store.balance(acc.id))}\nAkses Viewer: hanya melihat rekening.'),
          actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const LText('Tutup'))]));
      return;
    }
    final name=TextEditingController(text:acc.name),opening=TextEditingController(text:rupiahDigits(acc.opening));
    await showDialog<void>(context:context,builder:(d)=>ManagedDialogControllers(controllers:[name,opening],child:AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),title:const LText('Ubah Rekening'),
        content:Column(mainAxisSize:MainAxisSize.min,children:[
          FlatField(label:'Nama rekening',controller:name),const SizedBox(height:8),
          FlatField(label:'Saldo awal tercatat',controller:opening,numeric:true),
        ]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const LText('Batal')),
          TextButton(onPressed:()async{
            if(name.text.trim().isEmpty)return;
            try {await widget.store.editAccount(acc,name.text.trim(),amountOf(opening.text));
            if(d.mounted)Navigator.pop(d);
            } catch(e){if(d.mounted)notice(d,'Gagal mengubah rekening: $e');}
          },child:const LText('Simpan'))])));
  }
  Future<void> showTransfer() async {
    if(!widget.store.canEdit){notice(context,'Viewer tidak dapat memindahkan saldo.');return;}
    _repairSelection();
    if(widget.store.accounts.length<2){
      notice(context,'Pindah saldo membutuhkan setidaknya dua rekening.');
      return;
    }
    await showModalBottomSheet<void>(context:context,isScrollControlled:true,
        backgroundColor:kWhite,showDragHandle:true,
        shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(23))),
        builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>Padding(
            padding:EdgeInsets.only(left:20,right:20,bottom:MediaQuery.viewInsetsOf(ctx).bottom+20,top:3),
            child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
              const Row(children:[Expanded(child:LText('Pindah Saldo',style:TextStyle(fontWeight:FontWeight.w800,fontSize:18))),
                Icon(Icons.swap_horiz,color:kInk)]),const SizedBox(height:12),
              const FieldLabel('Dari rekening'),AccountPicker(store:widget.store,value:from,onChange:(v){
                update((){from=v;if(from==to)to=widget.store.accounts.where((a)=>a.id!=from).firstOrNull?.id??from;});}),
              const SizedBox(height:11),const FieldLabel('Ke rekening'),
              AccountPicker(store:widget.store,value:to,onChange:(v)=>update(()=>to=v)),
              const SizedBox(height:11),FlatField(label:'Nominal transfer',controller:amount,numeric:true,hint:'Rp200.000'),
              const SizedBox(height:11),FlatField(label:'Biaya admin (opsional)',controller:fee,numeric:true,hint:'Rp0'),
              const SizedBox(height:9),LText('Saldo tersedia: ${money(widget.store.balance(from))}',
                  style:const TextStyle(fontSize:11,color:kMute)),
              const SizedBox(height:14),PrimaryButton('Konfirmasi Pindah Saldo',onTap:sending?null:()async{
                if(!widget.store.canEdit){notice(ctx,'Viewer tidak dapat memindahkan saldo.');return;}
                final n=amountOf(amount.text),f=amountOf(fee.text);
                if(n<=0){notice(ctx,'Nominal transfer harus lebih dari nol.');return;}
                final ids=widget.store.accounts.map((a)=>a.id).toSet();
                if(!ids.contains(from)||!ids.contains(to)||from==to){
                  notice(ctx,'Pilih dua rekening berbeda yang masih tersedia.');return;
                }
                if(widget.store.balance(from)<n+f){
                  notice(ctx,'Saldo ${widget.store.accountName(from)} tidak cukup. '
                      'Dibutuhkan ${money(n+f)} termasuk biaya admin.');
                  return;
                }
                update(()=>sending=true);
                try {final ok=await widget.store.transfer(from,to,n,f);
                if(!ctx.mounted)return;
                if(!ok){notice(ctx,'Saldo tidak cukup, termasuk biaya admin.');return;}
                amount.clear();fee.text='0';Navigator.pop(ctx);
                if(mounted)notice(context,'Pindah saldo berhasil disimpan.');
                }catch(e){if(ctx.mounted)notice(ctx,'Pindah saldo gagal: $e');}
                finally{if(ctx.mounted)update(()=>sending=false);}
              }),
            ])))));
  }
  Widget _accountIcon(String name)=>AccountBrandIcon(name,size:43);
  @override Widget build(BuildContext context){
    final s=widget.store;_repairSelection();
    return ListView(padding:const EdgeInsets.fromLTRB(16,4,16,26),children:[
      const SakuinBrand(compact:true),const SizedBox(height:8),
      const ScreenHeader(title:'Rekening',subtitle:'Kelola semua sumber uang',horizontalPadding:0),
      FinanceHero(label:'Total saldo semua rekening',value:money(s.totalBalance),
          detail:'${s.accounts.length} rekening aktif',icon:Icons.account_balance_wallet_rounded),
      if(s.canEdit)...[const SizedBox(height:13),Row(children:[
        Expanded(child:PrimaryButton('Tambah Rekening',onTap:addAccount,icon:Icons.add)),
        const SizedBox(width:9),Expanded(child:PrimaryButton('Pindah saldo',outline:true,onTap:showTransfer,icon:Icons.swap_horiz)),
      ])] else ...[const SizedBox(height:13),const ReadOnlyBanner()],const SizedBox(height:18),
      const LText('Daftar Rekening',style:TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:kText)),
      const SizedBox(height:9),
      SakuinCard(padding:2,child:Column(children:[
        if(s.accounts.isEmpty)const Padding(padding:EdgeInsets.all(18),child:CaptionText('Belum ada rekening.')),
        for(final a in s.accounts)InkWell(onTap:()=>_editAccount(a),child:Padding(
            padding:const EdgeInsets.fromLTRB(13,11,12,11),child:Row(children:[
          _accountIcon(a.name),const SizedBox(width:11),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(a.name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:kText)),
            LText(accountTypeLabel(a.name),
                style:const TextStyle(fontSize:9,color:kMute)),
          ])),LText(money(s.balance(a.id)),style:const TextStyle(fontSize:11,fontWeight:FontWeight.w800,color:kText)),
          const SizedBox(width:5),const Icon(Icons.chevron_right,size:16,color:kMute),
        ]))),
      ])),const SizedBox(height:12),
      const Center(child:LText('Total saldo mencakup saldo awal rekening. Pemasukan hanya dari transaksi.',
          style:TextStyle(fontSize:9,color:kMute),textAlign:TextAlign.center)),
    ]);
  }
}

