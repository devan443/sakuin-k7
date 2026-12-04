part of 'main.dart';


class TransactionsPage extends StatefulWidget {
  const TransactionsPage({required this.store,super.key});final SakuinStore store;
  @override State<TransactionsPage> createState()=>_TransactionsPageState();
}
class _TransactionsPageState extends State<TransactionsPage> {
  int period=1;
  DateTime selectedDate=DateTime.now();
  bool _hideAmounts=false;
  bool _refreshing=false;

  Future<void> _pickHistoryDate() async {
    final result=await showDatePicker(
      context:context,
      initialDate:selectedDate,
      firstDate:DateTime(2020),
      lastDate:DateTime(2100),
      helpText:period==0?'Pilih tanggal transaksi':'Pilih tanggal pada bulan yang ingin ditampilkan',
    );
    if(!mounted || result==null)return;
    setState(()=>selectedDate=result);
  }

  Future<void> _refreshHistory() async {
    if(_refreshing)return;
    setState(()=>_refreshing=true);
    try {
      await widget.store.refreshFinance();
    } catch(e) {
      if(mounted)notice(context,'Riwayat gagal diperbarui: $e');
    } finally {
      if(mounted)setState(()=>_refreshing=false);
    }
  }

  @override Widget build(BuildContext context) {
    final store=widget.store,now=DateTime.now();
    final sorted=store.entries.where((e)=>e.time.year==selectedDate.year &&
        e.time.month==selectedDate.month &&
        (period==1 || e.time.day==selectedDate.day)).toList();
    final income=sorted.where((e)=>e.kind=='income').fold<int>(0,(sum,e)=>sum+e.amount);
    final expense=sorted.where((e)=>e.kind=='expense').fold<int>(0,(sum,e)=>sum+e.amount);
    final exceeded=store.exceededBudgets(now);
    final hasBudget=store.totalBudgetLimit>0;
    final spentInBudget=store.budgetedSpend(now);
    final nearBudget=hasBudget && spentInBudget*100>=store.totalBudgetLimit*80;
    return Stack(children:[
      RefreshIndicator(onRefresh:_refreshHistory,child:ListView(
          physics:const AlwaysScrollableScrollPhysics(),
          padding:const EdgeInsets.fromLTRB(16,15,16,88),children:[
        const SakuinBrand(compact:true),const SizedBox(height:12),
        Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const LText('WORKSPACE AKTIF',style:TextStyle(fontSize:9,color:kMute,letterSpacing:.8)),
          InkWell(onTap:()=>openPage(context,WorkspacePage(store:store)),child:Row(children:[
            Flexible(child:LText(store.workspaceName,style:TextStyle(fontSize:16,fontWeight:FontWeight.w800,color:store.darkMode?Colors.white:kBlueDark),overflow:TextOverflow.ellipsis)),
            const Icon(Icons.keyboard_arrow_down,color:kBlueDark,size:19),
          ])),
        ])),IconButton(
          tooltip:tr('Lihat pengingat anggaran'),
          onPressed:(){
            final message=!store.budgetAlerts
                ? 'Pengingat anggaran nonaktif.'
                : exceeded.isEmpty
                ? (hasBudget?'Tidak ada kategori yang melampaui batas bulan ini.':'Belum ada batas anggaran bulan ini.')
                : exceeded.map((b)=>'${tr(b.category)}: ${money(b.spent)} / ${money(b.limit)} (${tr('Melebihi batas')} ${money(b.excess)})').join('\n');
            showDialog<void>(context:context,builder:(dialog)=>AlertDialog(
              title:const LText('Pengingat Anggaran'),
              content:SingleChildScrollView(child:Text(tr(message))),
              actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const LText('Tutup'))],
            ));
          },
          icon:store.budgetAlerts && exceeded.isNotEmpty
              ? Badge(label:Text('${exceeded.length}'),child:const Icon(Icons.notifications_active_outlined,color:kNegative,size:21))
              : const Icon(Icons.notifications_none_outlined,color:kInk,size:21),
        ),
          CircleAvatar(radius:17,backgroundColor:kBlueDark,
              child:LText(store.accountInitials,style:const TextStyle(color:kWhite,fontSize:10,fontWeight:FontWeight.w800))),
        ]),const SizedBox(height:16),
        Container(padding:const EdgeInsets.fromLTRB(17,17,16,18),
            decoration:BoxDecoration(borderRadius:BorderRadius.circular(14),
                gradient:const LinearGradient(colors:[kBlueDark,kInk,kBlueLight],begin:Alignment.topLeft,end:Alignment.bottomRight),
                boxShadow:[BoxShadow(color:kInk.withOpacity(.15),blurRadius:16,offset:const Offset(0,6))]),
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Row(children:[const Expanded(child:LText('Total saldo tercatat',style:TextStyle(color:Colors.white70,fontSize:10))),
                IconButton(
                  tooltip:tr(_hideAmounts?'Tampilkan nominal':'Sembunyikan nominal'),
                  onPressed:()=>setState(()=>_hideAmounts=!_hideAmounts),
                  padding:EdgeInsets.zero,visualDensity:VisualDensity.compact,
                  constraints:const BoxConstraints(minWidth:32,minHeight:32),
                  icon:Icon(_hideAmounts?Icons.visibility_off_outlined:Icons.visibility_outlined,
                      color:Colors.white70,size:19),
                )]),
              const SizedBox(height:5),Row(children:[Expanded(child:FittedBox(alignment:Alignment.centerLeft,
                  fit:BoxFit.scaleDown,child:LText(_hideAmounts?'Rp••••••':money(store.totalBalance),style:const TextStyle(
                      color:kWhite,fontSize:27,fontWeight:FontWeight.w900)))),
                const LText('🪙',style:TextStyle(fontSize:35))]),
              const SizedBox(height:19),Row(children:[
                Expanded(child:_darkSummary('＋ Pemasukan',_hideAmounts?'Rp••••••':money(income))),
                Expanded(child:_darkSummary('－ Pengeluaran',_hideAmounts?'Rp••••••':money(expense))),
              ]),
            ])),const SizedBox(height:13),
        if(store.canEdit)ActionRow(icon:Icons.document_scanner_outlined,title:'Smart Scan',subtitle:'Pilih struk, catat transaksi',
            onTap:()=>openPage(context,ScanPage(store:store))),
        if(store.isViewer)const ReadOnlyBanner(),
        const SizedBox(height:9),if(store.budgetAlerts && (exceeded.isNotEmpty||nearBudget))
          InkWell(onTap:()=>openPage(context,BudgetPage(store:store)),child:SakuinCard(
              color:exceeded.isNotEmpty?kPinkSoft:kYellowSoft,padding:12,
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Row(children:[
                  Icon(Icons.warning_amber_rounded,color:exceeded.isEmpty?kOrange:kNegative,size:21),
                  const SizedBox(width:9),Expanded(child:LText(
                      exceeded.isNotEmpty
                          ? '${exceeded.length} kategori anggaran terlampaui'
                          : 'Pemakaian anggaran mendekati batas (${(spentInBudget*100/store.totalBudgetLimit).round()}%).',
                      maxLines:2,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w800,color:kText))),
                  const Icon(Icons.chevron_right,color:kText,size:18),
                ]),
                if(exceeded.isNotEmpty)...[
                  const SizedBox(height:5),
                  for(final b in exceeded.take(3))Padding(
                      padding:const EdgeInsets.only(left:30,bottom:2),
                      child:LText('${tr(b.category)}: lebih ${money(b.excess)}',
                          maxLines:2,style:const TextStyle(fontSize:10,color:kNegative))),
                  if(exceeded.length>3)Padding(
                      padding:const EdgeInsets.only(left:30),
                      child:LText('+${exceeded.length-3} kategori lainnya',
                          style:const TextStyle(fontSize:10,color:kMute))),
                ],
              ]))),
        const SizedBox(height:17),Row(children:[
          const Expanded(child:LText('Riwayat Transaksi',style:TextStyle(fontSize:14,color:kBlueDark,fontWeight:FontWeight.w800))),
          IconButton(
              tooltip:tr('Perbarui riwayat'),
              onPressed:_refreshing?null:_refreshHistory,
              icon:_refreshing
                  ? const SizedBox(width:17,height:17,child:CircularProgressIndicator(strokeWidth:2))
                  : const Icon(Icons.refresh,size:20,color:kInk)),
          TextButton(onPressed:()=>openPage(context,AllEntriesPage(store:store)),
              child:const LText('Lihat semua',style:TextStyle(fontSize:10,color:kInk,fontWeight:FontWeight.w700))),
        ]),PeriodStrip(selected:period,date:selectedDate,onPickDate:_pickHistoryDate,
            onSelect:(v)=>setState(()=>period=v)),
        const SizedBox(height:9),
        SakuinCard(padding:4,child:Column(children:[
          if(sorted.isEmpty)const Padding(padding:EdgeInsets.all(20),child:CaptionText('Belum ada transaksi pada periode ini.')),
          ...sorted.take(8).map((e)=>Padding(padding:const EdgeInsets.symmetric(horizontal:9),
              child:EntryRow(store:store,entry:e,hideAmount:_hideAmounts))),
        ])),
      ])),
      if(store.canEdit) Positioned(bottom:18,right:20,child:FloatingActionButton(
          heroTag:'sakuin-add',backgroundColor:kInk,foregroundColor:kWhite,
          shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)),
          onPressed:()=>openPage(context,TransactionFormPage(store:store)),
          child:const Icon(Icons.add,size:27))),
    ]);
  }
  Widget _darkSummary(String title,String value)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    LText(title,style:const TextStyle(fontSize:10,color:Colors.white70)),
    const SizedBox(height:4),LText(value,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w800,color:kWhite)),
  ]);
}


class TransactionFormPage extends StatefulWidget {
  const TransactionFormPage({required this.store,this.editing,super.key});
  final SakuinStore store;final PocketEntry? editing;
  @override State<TransactionFormPage> createState()=>_TransactionFormPageState();
}
class _TransactionFormPageState extends State<TransactionFormPage> {
  final value=TextEditingController(),description=TextEditingController(),note=TextEditingController();
  bool submitting=false;
  String kind='expense',category='Makanan & Minuman',accountId='',destinationId='';
  late DateTime date;
  @override void initState(){super.initState();
  final e=widget.editing;date=e?.time??DateTime.now();
  if(e!=null){value.text=rupiahDigits(e.amount);description.text=e.title;note.text=e.note;
  kind=e.kind;category=e.category;accountId=e.accountId;destinationId=e.destinationId;}
  else {accountId=widget.store.accounts.isEmpty?'':widget.store.accounts.first.id;
  destinationId=widget.store.accounts.length>1?widget.store.accounts[1].id:accountId;}
  }
  @override void dispose(){value.dispose();description.dispose();note.dispose();super.dispose();}
  Future<void> pickDate()async{
    final d=await showDatePicker(context:context,firstDate:DateTime(2020),lastDate:DateTime(2100),initialDate:date);
    if(!mounted)return;
    if(d!=null)setState(()=>date=d);
  }
  Future<void> chooseCategory()async {
    final c=await Navigator.of(context).push<String>(MaterialPageRoute(builder:(_)=>CategoryPage(selected:category)));
    if(!mounted)return;
    if(c!=null)setState(()=>category=c);
  }
  Future<void> saveEntry()async{
    if(!widget.store.canEdit) {notice(context,'Role Viewer hanya boleh melihat data.');return;}
    if(submitting)return;
    setState(()=>submitting=true);
    try {
      final amount=amountOf(value.text);
      if(accountId.isEmpty || amount<=0){notice(context,'Isi nominal dan pilih rekening.');return;}
      if(kind=='transfer') {
        if(widget.editing!=null){
          notice(context,'Untuk pindah saldo, buat transaksi baru agar transaksi lama tidak tertinggal.');return;
        }
        if(destinationId==accountId){notice(context,'Pilih rekening tujuan yang berbeda.');return;}
        if(!widget.store.accounts.any((a)=>a.id==destinationId)){
          notice(context,'Pilih rekening tujuan yang valid.');return;
        }
        if(widget.store.balance(accountId)<amount){
          notice(context,'Saldo rekening sumber tidak cukup untuk pindah saldo.');return;
        }
        try {
          final ok=await widget.store.transfer(accountId,destinationId,amount,0);
          if(!ok){if(mounted)notice(context,'Saldo tidak cukup atau rekening belum sesuai.');return;}
          if(mounted)Navigator.pop(context);
        } catch(e) {if(mounted)notice(context,'Gagal menyimpan transfer: $e');}
        return;
      }
      // Validasi cepat untuk membantu pengguna. Backend PHP tetap memeriksa
      // setiap mutasi, termasuk edit/hapus, agar saldo tidak bisa menjadi minus.
      final original=widget.editing;
      final restored=original!=null && original.accountId==accountId
          ? (original.kind=='expense'?original.amount:-original.amount) : 0;
      if(kind=='expense' && widget.store.balance(accountId)+restored<amount) {
        notice(context,'Saldo rekening tidak mencukupi. Pengeluaran dibatalkan agar saldo tidak minus.');
        return;
      }
      final item=PocketEntry(id:widget.editing?.id??makeId(),
          title:description.text.trim().isEmpty?(kind=='income'?'Pemasukan':'Pengeluaran'):description.text.trim(),
          category:kind=='income'?'Pemasukan':(category=='Pemasukan'?'Makanan & Minuman':category),accountId:accountId,amount:amount,kind:kind,time:date,note:note.text.trim());
      final duplicated=widget.store.entries.any((e)=>e.id!=item.id &&
          e.amount==item.amount && e.kind==item.kind &&
          e.accountId==item.accountId && e.category==item.category &&
          e.title.toLowerCase()==item.title.toLowerCase() &&
          e.time.year==item.time.year && e.time.month==item.time.month && e.time.day==item.time.day);
      if(duplicated){
        final continueSaving=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
          shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15)),
          title:const LText('Transaksi Serupa Ditemukan',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),
          content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
            const LText('Transaksi dengan nama, nominal, dan tanggal yang sama sudah tercatat.',style:TextStyle(fontSize:12)),
            const SizedBox(height:12),SakuinCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              const CaptionText('Transaksi yang sudah ada'),LText(item.title,style:const TextStyle(fontWeight:FontWeight.w700)),
              LText(money(item.amount)),LText(dateText(item.time),style:const TextStyle(fontSize:11,color:kMute)),
            ])),
          ]),actions:[
            TextButton(onPressed:()=>Navigator.pop(d,false),child:const LText('Batal')),
            TextButton(onPressed:()=>Navigator.pop(d,true),child:const LText('Tetap Simpan')),
          ],
        ));
        if(continueSaving!=true)return;
      }
      try {
        await widget.store.addEntry(item,editingId:widget.editing?.id);
        if(mounted)Navigator.pop(context);
      } catch(e) {if(mounted)notice(context,'Gagal menyimpan transaksi: $e');}
    } finally {if(mounted)setState(()=>submitting=false);}
  }
  Future<void> delete()async {
    if(!widget.store.canEdit || widget.editing==null || submitting)return;
    final yes=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
        title:const LText('Hapus transaksi?'),content:const LText('Perubahan saldo akan dihitung ulang.'),actions:[
          TextButton(onPressed:()=>Navigator.pop(d,false),child:const LText('Batal')),
          TextButton(onPressed:()=>Navigator.pop(d,true),child:const LText('Hapus'))]));
    if(!mounted || yes!=true)return;
    setState(()=>submitting=true);
    try {
      await widget.store.deleteEntry(widget.editing!.id);
      if(mounted)Navigator.pop(context);
    } catch(e) {
      if(mounted)notice(context,'Gagal menghapus transaksi: $e');
    } finally {
      if(mounted)setState(()=>submitting=false);
    }
  }
  @override Widget build(BuildContext context){
    final s=widget.store;
    if(!s.canEdit) return const ReadOnlyPage(title:'Transaksi hanya-baca');
    return Scaffold(body:SafeArea(child:Column(children:[
      ScreenHeader(title:widget.editing!=null?'Ubah Transaksi':'Tambah Transaksi',back:true),
      Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(16,8,16,22),children:[
        SegmentedTabs(options:const ['Pengeluaran','Pemasukan','Pindah Saldo'],
            selected:kind=='expense'?0:kind=='income'?1:2,onSelect:(n)=>setState(()=>kind=['expense','income','transfer'][n])),
        const SizedBox(height:15),
        if(kind=='expense')...[ActionRow(icon:Icons.document_scanner_outlined,title:'Smart Scan',
            subtitle:'Pindai struk, catat lebih cepat',onTap:()=>openPage(context,ScanPage(store:s))),const SizedBox(height:12)],
        SakuinCard(padding:13,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          CaptionText(kind=='income'?'Nominal pemasukan':kind=='transfer'?'Nominal pindah saldo':'Nominal pengeluaran'),
          TextField(controller:value,keyboardType:TextInputType.number,
              inputFormatters:const [RupiahInputFormatter()],
              style:const TextStyle(fontSize:28,fontWeight:FontWeight.w800),
              decoration:const InputDecoration(prefixText:'Rp',prefixStyle:TextStyle(fontSize:27,fontWeight:FontWeight.w800,color:kInk),
                  filled:false,border:InputBorder.none,enabledBorder:InputBorder.none,focusedBorder:InputBorder.none,hintText:'0',contentPadding:EdgeInsets.zero)),
        ])),const SizedBox(height:12),
        if(kind=='expense')...[ActionRow(icon:Icons.category_outlined,title:'Kategori',subtitle:category,onTap:chooseCategory),const SizedBox(height:10)],
        if(kind!='transfer')...[FlatField(label:'Deskripsi transaksi',controller:description,hint:'Tuliskan deskripsi transaksi'),const SizedBox(height:11)],
        Row(children:[Expanded(child:InkWell(onTap:pickDate,child:SakuinCard(color:kWhite,border:true,child:Column(
            crossAxisAlignment:CrossAxisAlignment.start,children:[const FieldLabel('Tanggal transaksi'),
          Row(children:[Expanded(child:LText(dateText(date),style:const TextStyle(fontSize:12))),const Icon(Icons.calendar_today_outlined,size:16)])])))),
          const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            const FieldLabel('Rekening'),AccountPicker(store:s,value:accountId,onChange:(id)=>setState(()=>accountId=id)),
          ]))]),
        if(kind=='transfer')...[const SizedBox(height:11),const FieldLabel('Ke rekening'),
          AccountPicker(store:s,value:destinationId,onChange:(id)=>setState(()=>destinationId=id))],
        if(kind!='transfer')...[const SizedBox(height:11),FlatField(label:'Catatan (opsional)',controller:note,hint:'Tambahkan catatan',lines:2)],
        const SizedBox(height:18),PrimaryButton(submitting?'Menyimpan...':
        (widget.editing!=null?'Simpan Perubahan':'Simpan'),
            onTap:submitting?null:saveEntry),
        if(widget.editing!=null)...[const SizedBox(height:10),PrimaryButton('Hapus Transaksi',
            outline:true,onTap:submitting?null:delete)],
      ])),
    ])));
  }
}


class CategoryPage extends StatefulWidget {
  const CategoryPage({required this.selected,super.key});final String selected;
  @override State<CategoryPage> createState()=>_CategoryPageState();
}
class _CategoryPageState extends State<CategoryPage> {
  String chosen='',query='';
  @override void initState(){super.initState();chosen=widget.selected;}
  @override Widget build(BuildContext context){
    final items=SakuinStore.categories.where((e)=>e.toLowerCase().contains(query.toLowerCase())).toList();
    return Scaffold(body:SafeArea(child:Column(children:[
      const ScreenHeader(title:'Kategori Pengeluaran',subtitle:'Pilih kategori transaksi',back:true),
      Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:TextField(
          onChanged:(q)=>setState(()=>query=q),decoration:InputDecoration(
          prefixIcon:Icon(Icons.search,color:kMute,size:19),hintText:tr('Cari kategori...')))),
      const SizedBox(height:13),const Padding(padding:EdgeInsets.symmetric(horizontal:16),
          child:Align(alignment:Alignment.centerLeft,child:LText('Cari kategori',style:TextStyle(fontSize:11,color:kMute)))),
      const SizedBox(height:8),Expanded(child:ListView(padding:const EdgeInsets.symmetric(horizontal:16),children:[
        SakuinCard(padding:3,child:Column(children:[for(final cat in items)
          InkWell(onTap:()=>Navigator.pop(context,cat),child:Padding(
              padding:const EdgeInsets.symmetric(horizontal:12,vertical:11),child:Row(children:[
            CategoryGlyph(cat,size:35),const SizedBox(width:11),
            Expanded(child:LText(cat,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:kText))),
            Icon(cat==chosen?Icons.check_rounded:Icons.chevron_right_rounded,
                color:cat==chosen?kPositive:kMute,size:19),
          ])))])),
      ])),
    ])));
  }
}

class AllEntriesPage extends StatelessWidget {const AllEntriesPage({required this.store,super.key});final SakuinStore store;
@override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Column(children:[
  const ScreenHeader(title:'Semua Transaksi',back:true),
  Expanded(child:AnimatedBuilder(animation:store,builder:(context,_)=>ListView(
      padding:const EdgeInsets.symmetric(horizontal:16),children:store.entries.map((e)=>EntryRow(store:store,entry:e)).toList()))),
])));
}

