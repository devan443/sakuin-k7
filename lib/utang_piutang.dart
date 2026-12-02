part of 'main.dart';

// ================================
// Bagian: pages/debts/debt_page.dart
// ================================
class DebtPage extends StatefulWidget {const DebtPage({required this.store,super.key});final SakuinStore store;
@override State<DebtPage> createState()=>_DebtPageState();}
class _DebtPageState extends State<DebtPage> {
  bool isDebt=true;
  @override Widget build(BuildContext context){
    final s=widget.store,active=s.debts.where((d)=>d.isDebt==isDebt).toList();
    return ListView(padding:const EdgeInsets.fromLTRB(16,4,16,28),children:[
      ScreenHeader(title:'Hutang & Piutang',subtitle:'Catatan pinjaman dan pembayaran',horizontalPadding:0),
      SegmentedTabs(options:const ['Hutang','Piutang'],selected:isDebt?0:1,
        onSelect:(n)=>setState(()=>isDebt=n==0)),
      const SizedBox(height:13),FinanceHero(label:'Total ${isDebt?'hutang':'piutang'} belum dibayar',
        value:money(s.debtSum(isDebt)),
        detail:'${active.where((d)=>d.remaining>0).length} catatan aktif',icon:Icons.people_outline),
      const SizedBox(height:18),Text('Daftar ${isDebt?'Hutang':'Piutang'}',
        style:const TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:kText)),
      const SizedBox(height:9),
      if(active.isEmpty)const SakuinCard(child:CaptionText('Belum ada catatan pada kategori ini.')),
      for(final d in active)Padding(padding:const EdgeInsets.only(bottom:9),
        child:InkWell(onTap:d.remaining==0?null:()=>_pay(context,d),child:SakuinCard(child:Row(children:[
          CircleAvatar(radius:19,backgroundColor:kBlueTint,
            child:Text(initials(d.name),style:const TextStyle(color:kInk,fontWeight:FontWeight.w800,fontSize:11))),
          const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(d.name,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:kText)),
            const SizedBox(height:3),Text(d.remaining==0?'Lunas':'Sisa ${money(d.remaining)} dari ${money(d.total)}',
              style:TextStyle(fontSize:9,color:d.remaining==0?kPositive:kMute)),
          ])),Text(money(d.remaining),style:const TextStyle(color:kBlueDark,fontSize:10,fontWeight:FontWeight.w800)),
          const Icon(Icons.chevron_right,color:kMute,size:17),
        ])))),const SizedBox(height:9),
      PrimaryButton('+ Tambah ${isDebt?'Hutang':'Piutang'}',
        onTap:()=>openPage(context,DebtFormPage(store:s,isDebt:isDebt))),
      const SizedBox(height:12),const CaptionText('Ketuk catatan untuk mencatat pembayaran atau pelunasan.'),
    ]);
  }
  Future<void> _pay(BuildContext context,PocketDebt debt)async{
    final input=TextEditingController(),selected=ValueNotifier<String>(debt.accountId);
    await showDialog<void>(context:context,builder:(d)=>AlertDialog(
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15)),
      title:const Text('Perbarui Pembayaran',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('${debt.name} · ${debt.isDebt?'Hutang':'Piutang'}',style:const TextStyle(fontSize:12,color:kMute)),
        const SizedBox(height:12),SakuinCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          CaptionText('Nominal awal ${money(debt.total)}'),
          Text('Sisa ${debt.isDebt?'hutang':'piutang'} ${money(debt.remaining)}',
              style:const TextStyle(fontWeight:FontWeight.w800,fontSize:12)),
        ])),const SizedBox(height:12),FlatField(label:'Nominal pembayaran',controller:input,numeric:true,hint:'Rp250.000'),
        const SizedBox(height:10),const FieldLabel('Rekening'),
        ValueListenableBuilder<String>(valueListenable:selected,builder:(c,val,_)=>AccountPicker(
            store:widget.store,value:val,onChange:(v)=>selected.value=v)),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Batal')),
      TextButton(onPressed:() async {
        try {
          final ok=await widget.store.payDebt(debt,amountOf(input.text),selected.value);
          if(!ok){if(d.mounted)notice(d,'Periksa jumlah pembayaran dan saldo rekening.');return;}
          if(d.mounted)Navigator.pop(d);
        } catch(e) {if(d.mounted)notice(d,'Gagal mencatat pembayaran: $e');}
      },child:const Text('Simpan Pembayaran'))],
    ));
  }
}

// ================================
// Bagian: pages/debts/debt_form_page.dart
// ================================
class DebtFormPage extends StatefulWidget {const DebtFormPage({required this.store,required this.isDebt,super.key});
final SakuinStore store;final bool isDebt;
@override State<DebtFormPage> createState()=>_DebtFormPageState();}
class _DebtFormPageState extends State<DebtFormPage>{
  final amount=TextEditingController(),name=TextEditingController(),paid=TextEditingController(text:'0'),note=TextEditingController();
  late String account;
  @override void initState(){super.initState();account=widget.store.accounts.isEmpty?'':widget.store.accounts.first.id;}
  @override void dispose(){amount.dispose();name.dispose();paid.dispose();note.dispose();super.dispose();}
  Future<void> save() async {
    final val=amountOf(amount.text);
    if(name.text.trim().isEmpty || val<=0 || account.isEmpty){notice(context,'Isi nama pihak, nominal, dan rekening.');return;}
    if(!widget.isDebt && widget.store.balance(account)<val){
      notice(context,'Saldo rekening sumber tidak cukup.');return;}
    final initialPaid=amountOf(paid.text);
    if(initialPaid>val){notice(context,'Pembayaran awal tidak boleh melebihi nominal.');return;}
    final newDebt=PocketDebt(id:makeId(),name:name.text.trim(),total:val,
        remaining:val,isDebt:widget.isDebt,accountId:account,date:DateTime.now(),note:note.text.trim());
    if(initialPaid>0) {
      notice(context,'Buat hutang/piutang dahulu dengan pembayaran awal Rp0. Setelah tersimpan, gunakan Perbarui Pembayaran.');
      return;
    }
    try {
      await widget.store.addDebt(newDebt);
      if(mounted)Navigator.pop(context);
    } catch(e) {if(mounted)notice(context,'Gagal mencatat hutang/piutang: $e');}
  }
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Column(children:[
    ScreenHeader(title:'Tambah ${widget.isDebt?'Hutang':'Piutang'}',back:true),
    Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(16,10,16,20),children:[
      SegmentedDisplay(options:const ['Hutang','Piutang'],active:widget.isDebt?0:1),const SizedBox(height:12),
      SakuinCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        CaptionText('Nominal ${widget.isDebt?'hutang':'piutang'}'),TextField(controller:amount,
            keyboardType:TextInputType.number,
            inputFormatters:const [RupiahInputFormatter()],
            style:const TextStyle(fontSize:26,fontWeight:FontWeight.w800),
            decoration:const InputDecoration(prefixText:'Rp',hintText:'0',filled:false,
                border:InputBorder.none,enabledBorder:InputBorder.none,focusedBorder:InputBorder.none,contentPadding:EdgeInsets.zero)),
      ])),const SizedBox(height:10),
      FlatField(label:widget.isDebt?'Nama pemberi pinjaman':'Nama peminjam',controller:name,
          hint:'Nama pihak terkait'),const SizedBox(height:10),
      SakuinCard(color:kWhite,border:true,child:Row(children:[Expanded(child:Column(
          crossAxisAlignment:CrossAxisAlignment.start,children:[const FieldLabel('Tanggal transaksi'),
        Text(dateText(DateTime.now()),style:const TextStyle(fontSize:12))])),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const FieldLabel('Jatuh tempo'),Text(dateText(DateTime.now().add(const Duration(days:30))),
              style:const TextStyle(fontSize:12))]))])),const SizedBox(height:10),
      const FieldLabel('Rekening sumber / penerima'),AccountPicker(store:widget.store,value:account,
          onChange:(v)=>setState(()=>account=v)),const SizedBox(height:10),
      FlatField(label:widget.isDebt?'Sudah dibayar (opsional)':'Sudah diterima (opsional)',controller:paid,
          numeric:true,hint:'Rp0'),const SizedBox(height:10),
      FlatField(label:'Catatan',controller:note,hint:'Catatan pinjaman'),const SizedBox(height:12),
      SakuinCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Sisa ${widget.isDebt?'hutang':'piutang'}: ${money(amountOf(amount.text))}',
            style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
        const CaptionText('Status awal: Belum dibayar'),
      ])),const SizedBox(height:12),
      PrimaryButton('Simpan ${widget.isDebt?'Hutang':'Piutang'}',onTap:save),
    ])),
  ])));
}

