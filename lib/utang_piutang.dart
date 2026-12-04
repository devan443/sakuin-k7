part of 'main.dart';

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
      const SizedBox(height:18),LText('Daftar ${isDebt?'Hutang':'Piutang'}',
          style:const TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:kText)),
      const SizedBox(height:9),
      if(active.isEmpty)const SakuinCard(child:CaptionText('Belum ada catatan pada kategori ini.')),
      for(final d in active)Padding(padding:const EdgeInsets.only(bottom:9),
          child:InkWell(onTap:d.remaining==0||!s.canEdit?null:()=>_pay(context,d),child:SakuinCard(child:Row(children:[
            CircleAvatar(radius:19,backgroundColor:kBlueTint,
                child:LText(initials(d.name),style:const TextStyle(color:kInk,fontWeight:FontWeight.w800,fontSize:11))),
            const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(d.name,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:kText)),
              const SizedBox(height:3),LText(d.remaining==0?'Lunas':'Sisa ${money(d.remaining)} dari ${money(d.total)}',
                  style:TextStyle(fontSize:9,color:d.remaining==0?kPositive:kMute)),
            ])),LText(money(d.remaining),style:const TextStyle(color:kBlueDark,fontSize:10,fontWeight:FontWeight.w800)),
            const Icon(Icons.chevron_right,color:kMute,size:17),
          ])))),const SizedBox(height:9),
      if(s.canEdit)PrimaryButton('+ Tambah ${isDebt?'Hutang':'Piutang'}',
          onTap:()=>openPage(context,DebtFormPage(store:s,isDebt:isDebt)))
      else const ReadOnlyBanner(),
      const SizedBox(height:12),const CaptionText('Ketuk catatan untuk mencatat pembayaran atau pelunasan.'),
    ]);
  }
  Future<void> _pay(BuildContext context,PocketDebt debt)async{
    if(!widget.store.canEdit){notice(context,'Viewer tidak dapat mengubah pembayaran.');return;}
    final input=TextEditingController(),selected=ValueNotifier<String>(debt.accountId);
    bool paying=false;
    try {
      await showDialog<void>(context:context,builder:(d)=>ManagedDialogControllers(
          controllers:[input,selected], child:StatefulBuilder(
          builder:(d,update)=>AlertDialog(
            scrollable:true, insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
            shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15)),
            title:const LText('Perbarui Pembayaran',maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),
            content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
              LText('${debt.name} · ${tr(debt.isDebt?'Hutang':'Piutang')}',style:const TextStyle(fontSize:12,color:kMute)),
              const SizedBox(height:12),SakuinCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                CaptionText('Nominal awal ${money(debt.total)}'),
                LText('Sisa ${debt.isDebt?'hutang':'piutang'} ${money(debt.remaining)}',
                    style:const TextStyle(fontWeight:FontWeight.w800,fontSize:12)),
              ])),const SizedBox(height:12),FlatField(label:'Nominal pembayaran',controller:input,numeric:true,hint:'Rp250.000'),
              const SizedBox(height:10),const FieldLabel('Rekening'),
              ValueListenableBuilder<String>(valueListenable:selected,builder:(c,val,_)=>AccountPicker(
                  store:widget.store,value:val,onChange:(v)=>selected.value=v)),
            ]),actions:[TextButton(onPressed:paying?null:()=>Navigator.pop(d),child:const LText('Batal')),
            TextButton(onPressed:paying?null:() async {
              if(!widget.store.canEdit){notice(d,'Viewer tidak dapat mengubah pembayaran.');return;}
              final nominal=amountOf(input.text),rekening=selected.value;
              if(nominal<=0 || nominal>debt.remaining){
                notice(d,'Pembayaran harus lebih dari nol dan tidak melebihi sisa ${money(debt.remaining)}.');return;
              }
              if(!widget.store.accounts.any((a)=>a.id==rekening)){
                notice(d,'Pilih rekening pembayaran yang masih tersedia.');return;
              }
              if(debt.isDebt && widget.store.balance(rekening)<nominal){
                notice(d,'Saldo rekening tidak cukup untuk pembayaran hutang.');return;
              }
              update(()=>paying=true);
              try {
                final ok=await widget.store.payDebt(debt,nominal,rekening);
                if(!d.mounted)return;
                if(!ok){notice(d,'Pembayaran ditolak. Periksa jumlah dan saldo.');return;}
                Navigator.pop(d);
              } catch(e) {if(d.mounted)notice(d,'Gagal mencatat pembayaran: $e');}
              finally {if(d.mounted)update(()=>paying=false);}
            },child:LText(paying?'Menyimpan...':'Simpan Pembayaran'))],
          ))));
    } finally {
      // Controllers are disposed after dialog's exit animation by ManagedDialogControllers.
    }
  }
}

class DebtFormPage extends StatefulWidget {const DebtFormPage({required this.store,required this.isDebt,super.key});
final SakuinStore store;final bool isDebt;
@override State<DebtFormPage> createState()=>_DebtFormPageState();}
class _DebtFormPageState extends State<DebtFormPage>{
  final amount=TextEditingController(),name=TextEditingController(),paid=TextEditingController(text:'0'),note=TextEditingController();
  late String account;
  late bool isDebt;
  DateTime transactionDate=DateTime.now();
  DateTime? dueDate=DateTime.now().add(const Duration(days:30));
  bool saving=false, confirming=false;

  Future<void> chooseTransactionDate() async {
    final selected=await showDatePicker(context:context,
        initialDate:transactionDate,firstDate:DateTime(2020),lastDate:DateTime(2100),
        helpText:'Pilih tanggal pinjaman');
    if(!mounted || selected==null)return;
    setState(() {
      transactionDate=selected;
      if(dueDate!=null && dueDate!.isBefore(selected)) {
        final recommended=selected.add(const Duration(days:30));
        final maxDate=DateTime(2100,12,31);
        dueDate=recommended.isAfter(maxDate)?selected:recommended;
      }
    });
  }

  Future<void> chooseDueDate() async {
    final first=transactionDate;
    final current=dueDate==null || dueDate!.isBefore(first)?first:dueDate!;
    final selected=await showDatePicker(context:context,
        initialDate:current,firstDate:first,lastDate:DateTime(2100),
        helpText:'Pilih tanggal jatuh tempo');
    if(!mounted || selected==null)return;
    setState(()=>dueDate=selected);
  }
  @override void initState(){super.initState();
  isDebt=widget.isDebt;
  account=widget.store.accounts.isEmpty?'':widget.store.accounts.first.id;
  amount.addListener(_updateRemaining);
  }
  void _updateRemaining(){if(mounted)setState((){});}
  @override void dispose(){amount.removeListener(_updateRemaining);amount.dispose();name.dispose();paid.dispose();note.dispose();super.dispose();}
  Future<void> save() async {
    if(!widget.store.canEdit){notice(context,'Viewer tidak dapat mencatat hutang/piutang.');return;}
    if(saving||confirming)return;
    final val=amountOf(amount.text);
    if(name.text.trim().isEmpty || val<=0 || account.isEmpty){notice(context,'Isi nama pihak, nominal, dan rekening.');return;}
    if(!isDebt && widget.store.balance(account)<val){
      notice(context,'Saldo rekening sumber tidak cukup.');return;}
    final initialPaid=amountOf(paid.text);
    if(initialPaid>val){notice(context,'Pembayaran awal tidak boleh melebihi nominal.');return;}
    final newDebt=PocketDebt(id:makeId(),name:name.text.trim(),total:val,
        remaining:val,isDebt:isDebt,accountId:account,
        date:transactionDate,dueDate:dueDate,note:note.text.trim());
    if(initialPaid>0) {
      notice(context,'Buat hutang/piutang dahulu dengan pembayaran awal Rp0. Setelah tersimpan, gunakan Perbarui Pembayaran.');
      return;
    }

    setState(()=>confirming=true);
    final confirmed=await showDialog<bool>(context:context,builder:(dialog)=>AlertDialog(
      title:const LText('Konfirmasi dampak saldo'),
      content:LText(isDebt
          ? 'Backend saat ini menambah saldo rekening ketika hutang dibuat, lalu menguranginya saat dibayar. Lanjut hanya jika uang pinjaman benar-benar baru diterima.'
          : 'Backend saat ini mengurangi saldo rekening ketika piutang dibuat, lalu menambahnya saat dilunasi. Lanjut hanya jika uang benar-benar baru dipinjamkan.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(dialog,false),child:const LText('Batal')),
        TextButton(onPressed:()=>Navigator.pop(dialog,true),child:const LText('Lanjut Catat')),
      ],
    ));
    if(!mounted)return;
    setState(()=>confirming=false);
    if(confirmed!=true)return;
    setState(()=>saving=true);
    try {
      await widget.store.addDebt(newDebt);
      if(mounted)Navigator.pop(context);
    } catch(e) {if(mounted)notice(context,'Gagal mencatat hutang/piutang: $e');}
    finally {if(mounted)setState(()=>saving=false);}
  }
  @override Widget build(BuildContext context)=>!widget.store.canEdit
      ? const ReadOnlyPage(title:'Hutang/Piutang hanya-baca')
      : Scaffold(body:SafeArea(child:Column(children:[
    ScreenHeader(title:'Tambah ${isDebt?'Hutang':'Piutang'}',back:true),
    Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(16,10,16,20),children:[
      SegmentedTabs(options:const ['Hutang','Piutang'],selected:isDebt?0:1,
          onSelect:(n)=>setState(()=>isDebt=n==0)),const SizedBox(height:12),
      SakuinCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        CaptionText('Nominal ${isDebt?'hutang':'piutang'}'),TextField(controller:amount,
            keyboardType:TextInputType.number,
            inputFormatters:const [RupiahInputFormatter()],
            style:const TextStyle(fontSize:26,fontWeight:FontWeight.w800),
            decoration:const InputDecoration(prefixText:'Rp',hintText:'0',filled:false,
                border:InputBorder.none,enabledBorder:InputBorder.none,focusedBorder:InputBorder.none,contentPadding:EdgeInsets.zero)),
      ])),const SizedBox(height:10),
      FlatField(label:isDebt?'Nama pemberi pinjaman':'Nama peminjam',controller:name,
          hint:'Nama pihak terkait'),const SizedBox(height:10),
      SakuinCard(color:kWhite,border:true,child:Row(children:[
        Expanded(child:InkWell(onTap:chooseTransactionDate,borderRadius:BorderRadius.circular(8),
            child:Padding(padding:const EdgeInsets.symmetric(vertical:8),
                child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  const FieldLabel('Tanggal transaksi'),
                  Row(children:[Flexible(child:LText(dateText(transactionDate),
                      style:const TextStyle(fontSize:12),maxLines:2)),
                    const SizedBox(width:3),const Icon(Icons.calendar_month_outlined,size:16,color:kInk)]),
                ])))),
        const SizedBox(width:12),
        Expanded(child:InkWell(onTap:chooseDueDate,borderRadius:BorderRadius.circular(8),
            child:Padding(padding:const EdgeInsets.symmetric(vertical:8),
                child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  const FieldLabel('Jatuh tempo'),
                  Row(children:[Flexible(child:LText(dueDate==null?'Belum ditentukan':dateText(dueDate!),
                      style:const TextStyle(fontSize:12),maxLines:2)),
                    const SizedBox(width:3),const Icon(Icons.calendar_month_outlined,size:16,color:kInk)]),
                ])))),
      ])),const SizedBox(height:10),
      const FieldLabel('Rekening sumber / penerima'),AccountPicker(store:widget.store,value:account,
          onChange:(v)=>setState(()=>account=v)),const SizedBox(height:5),
      const CaptionText('Catatan baru memengaruhi saldo rekening pada backend yang terpasang. Pinjaman lama yang sudah tercakup dalam saldo awal jangan dicatat ulang.'),
      const SizedBox(height:10),
      FlatField(label:isDebt?'Sudah dibayar (opsional)':'Sudah diterima (opsional)',controller:paid,
          numeric:true,hint:'Rp0'),
      const SizedBox(height:5),const CaptionText('Pembayaran awal harus Rp0. Pembayaran berikutnya dicatat melalui Perbarui Pembayaran.'),
      const SizedBox(height:10),
      FlatField(label:'Catatan',controller:note,hint:'Catatan pinjaman'),const SizedBox(height:12),
      SakuinCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        LText('Sisa ${isDebt?'hutang':'piutang'}: ${money(amountOf(amount.text))}',
            style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
        const CaptionText('Status awal: Belum dibayar'),
      ])),const SizedBox(height:12),
      PrimaryButton(saving?'Menyimpan...':'Simpan ${isDebt?'Hutang':'Piutang'}',
          onTap:saving?null:save),
    ])),
  ])));
}

