part of 'main.dart';


const _warnaKategoriRekap = [kInk, kOrange, kPurple, kTeal, kNegative];

class DonutPainter extends CustomPainter {
  DonutPainter(this.values);final List<int> values;
  @override void paint(Canvas canvas,Size size){
    final center=Offset(size.width/2,size.height/2);
    final paint=Paint()..style=PaintingStyle.stroke..strokeWidth=13;
    final radius=min(size.width,size.height)/2-9;
    final rect=Rect.fromCircle(center:center,radius:radius);
    canvas.drawArc(rect,0,2*pi,false,paint..color=kLine);
    final total=values.fold<int>(0,(s,n)=>s+n);
    if(total<=0)return;
    const palette=_warnaKategoriRekap;
    var start=-pi/2;
    for(var i=0;i<values.length;i++){
      final sweep=2*pi*values[i]/total;
      paint.color=palette[i%palette.length];canvas.drawArc(rect,start,sweep,false,paint);
      start+=sweep;
    }
  }
  @override bool shouldRepaint(covariant DonutPainter old)=>old.values.toString()!=values.toString();
}

// ================================
// Bagian: pages/recap/recap_page.dart
// ================================
class RecapPage extends StatefulWidget {
  const RecapPage({required this.store,super.key});final SakuinStore store;
  @override State<RecapPage> createState()=>_RecapPageState();
}
class _RecapPageState extends State<RecapPage> {
  int period=1;DateTimeRange? range;
  Future<void> selectPeriod(int selected)async{
    if(selected==2){
      final current=range??DateTimeRange(start:DateTime.now().subtract(const Duration(days:7)),end:DateTime.now());
      final result=await showDateRangePicker(context:context,firstDate:DateTime(2020),
          lastDate:DateTime(2100),initialDateRange:current);
      if(result==null||!mounted)return;
      setState((){period=2;range=result;});
    }else setState(()=>period=selected);
  }
  @override Widget build(BuildContext context){
    final s=widget.store,now=DateTime.now();
    bool matches(PocketEntry e){
      if(period==0)return e.time.year==now.year&&e.time.month==now.month&&e.time.day==now.day;
      if(period==1)return e.time.year==now.year&&e.time.month==now.month;
      if(range==null)return false;
      final d=DateTime(e.time.year,e.time.month,e.time.day);
      return !d.isBefore(range!.start)&&!d.isAfter(range!.end);
    }
    final filtered=s.entries.where(matches).toList();
    final income=filtered.where((e)=>e.kind=='income').fold<int>(0,(t,e)=>t+e.amount);
    final expense=filtered.where((e)=>e.kind=='expense').fold<int>(0,(t,e)=>t+e.amount);
    final cats=<String,int>{};
    for(final e in filtered.where((e)=>e.kind=='expense')){
      final category=e.category.trim().isEmpty?'Tanpa kategori':e.category.trim();
      cats[category]=(cats[category]??0)+e.amount;
    }
    final ranked=cats.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
    // Gabungkan kategori di luar empat terbesar agar diagram dan legenda konsisten.
    final kategoriDitampilkan=<MapEntry<String,int>>[
      ...ranked.take(4),
      if(ranked.length>4)MapEntry('Lainnya',
          ranked.skip(4).fold<int>(0,(total,item)=>total+item.value)),
    ];
    final cashflow=List.generate(5,(index){
      final d=DateTime(now.year,now.month-4+index);
      final group=s.entries.where((e)=>e.time.year==d.year&&e.time.month==d.month);
      return (label:['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'][d.month-1],
      income:group.where((e)=>e.kind=='income').fold<int>(0,(v,e)=>v+e.amount),
      expense:group.where((e)=>e.kind=='expense').fold<int>(0,(v,e)=>v+e.amount));
    });
    final maxBar=cashflow.fold<int>(0,(m,e)=>max(m,max(e.income,e.expense)));
    return ListView(padding:const EdgeInsets.fromLTRB(16,4,16,28),children:[
      ScreenHeader(title:'Rekap Keuangan',subtitle:'Grafik & laporan transaksi',store:s,horizontalPadding:0),
      SegmentedTabs(options:const ['Hari','Bulan','Kustom'],selected:period,onSelect:selectPeriod),
      if(period==2 && range!=null)...[
        const SizedBox(height:8),
        LText('Periode: ${dateText(range!.start)} – ${dateText(range!.end)}',
            style:const TextStyle(fontSize:10,color:kMute)),
      ],
      const SizedBox(height:14),Row(children:[
        Expanded(child:SakuinCard(color:kMint,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const LText('Pemasukan',style:TextStyle(color:kPositive,fontSize:10,fontWeight:FontWeight.w700)),
          const SizedBox(height:8),FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,
              child:LText(money(income),style:const TextStyle(fontSize:16,fontWeight:FontWeight.w900,color:kBlueDark))),
        ]))),const SizedBox(width:9),
        Expanded(child:SakuinCard(color:kPinkSoft,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const LText('Pengeluaran',style:TextStyle(color:kNegative,fontSize:10,fontWeight:FontWeight.w700)),
          const SizedBox(height:8),FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,
              child:LText(money(expense),style:const TextStyle(fontSize:16,fontWeight:FontWeight.w900,color:kBlueDark))),
        ]))),
      ]),const SizedBox(height:9),
      SakuinCard(child:Row(children:[
        const Expanded(child:LText('Arus kas bersih periode dipilih',
            style:TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:kText))),
        LText(money(income-expense),style:TextStyle(fontSize:13,fontWeight:FontWeight.w800,
            color:income>=expense?kPositive:kNegative)),
      ])),const SizedBox(height:16),
      const LText('Grafik Arus Kas — 5 Bulan Terakhir',
          style:TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:kText)),
      const SizedBox(height:8),SakuinCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Row(children:[Expanded(child:LText('Tren bulanan (tidak mengikuti filter ringkasan)',
            style:TextStyle(fontSize:11,fontWeight:FontWeight.w800))),
          Icon(Icons.bar_chart_outlined,color:kInk,size:18)]),
        const SizedBox(height:14),
        if(maxBar==0)
          const SizedBox(height:155,child:Center(
              child:CaptionText('Belum ada pemasukan atau pengeluaran dalam 5 bulan terakhir.')))
        else
          SizedBox(height:155,child:Row(crossAxisAlignment:CrossAxisAlignment.end,
              children:[for(final m in cashflow)Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.end,children:[
                Expanded(child:Row(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.end,children:[
                  _cashBar(m.income,maxBar,kPositive),const SizedBox(width:4),_cashBar(m.expense,maxBar,kNegative),
                ])),const SizedBox(height:7),LText(m.label,style:const TextStyle(fontSize:9,color:kMute)),
              ]))])),
        const SizedBox(height:12),
        const Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          Icon(Icons.circle,color:kPositive,size:10),SizedBox(width:4),LText('Pemasukan',style:TextStyle(fontSize:9,color:kMute)),
          SizedBox(width:15),Icon(Icons.circle,color:kNegative,size:10),SizedBox(width:4),
          LText('Pengeluaran',style:TextStyle(fontSize:9,color:kMute)),
        ]),
      ])),const SizedBox(height:16),
      const LText('Pengeluaran per Kategori',style:TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:kText)),
      const SizedBox(height:8),SakuinCard(child:Row(children:[
        SizedBox(width:122,height:122,child:CustomPaint(
            painter:DonutPainter(kategoriDitampilkan.map((e)=>e.value).toList()),
            child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
              const LText('Total',style:TextStyle(fontSize:9,color:kMute)),
              FittedBox(fit:BoxFit.scaleDown,child:LText(money(expense),
                  style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:kText))),
            ])))),const SizedBox(width:13),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          if(kategoriDitampilkan.isEmpty)const CaptionText('Belum ada pengeluaran.'),
          for(var i=0;i<kategoriDitampilkan.length;i++)Padding(
              padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[
            Container(width:8,height:8,decoration:BoxDecoration(color:_warnaKategoriRekap[i],
                borderRadius:BorderRadius.circular(3))),
            const SizedBox(width:6),Expanded(child:LText(tr(kategoriDitampilkan[i].key),
                style:const TextStyle(fontSize:9,color:kText),
                maxLines:1,overflow:TextOverflow.ellipsis)),
            LText('${expense==0?0:(100*kategoriDitampilkan[i].value/expense).round()}%',
                style:const TextStyle(fontSize:9,fontWeight:FontWeight.w800,color:kText)),
          ])),
        ])),
      ])),const SizedBox(height:12),
      Row(children:[Expanded(child:MiniShortcut(icon:Icons.account_balance_wallet_outlined,
          title:'Smart Budget',subtitle:'Atur batas pengeluaran',onTap:()=>openPage(context,BudgetPage(store:s)))),
        const SizedBox(width:8),Expanded(child:MiniShortcut(icon:Icons.lightbulb_outline,
            title:'Spending Insight',subtitle:'Evaluasi keuangan',onTap:()=>openPage(context,InsightPage(store:s))))]),
      const SizedBox(height:12),const LText('Grafik menggunakan data transaksi yang dimuat dari server.',
          style:TextStyle(fontSize:9,color:kMute)),
    ]);
  }
  Widget _cashBar(int value,int maximum,Color color)=>Container(
      width:14,height:maximum==0?3:max(3.0,115.0*value/maximum),
      decoration:BoxDecoration(color:color,borderRadius:const BorderRadius.vertical(top:Radius.circular(4))));
}

class BudgetPage extends StatefulWidget {
  const BudgetPage({required this.store,super.key});final SakuinStore store;
  @override State<BudgetPage> createState()=>_BudgetPageState();
}
class _BudgetPageState extends State<BudgetPage>{
  Future<void> editLimit(String key)async {
    if(!widget.store.canEdit){notice(context,'Viewer hanya dapat melihat anggaran.');return;}
    final controller=TextEditingController(text:rupiahDigits(widget.store.budgets[key]??0));
    await showDialog<void>(context:context,builder:(d)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),title:LText('Ubah Anggaran $key'),
        content:FlatField(label:'Batas nominal',controller:controller,numeric:true),actions:[
          TextButton(onPressed:()=>Navigator.pop(d),child:const LText('Batal')),
          TextButton(onPressed:()async{
            try {await widget.store.setBudget(key,amountOf(controller.text));
            if(d.mounted)Navigator.pop(d);
            }catch(e){if(d.mounted)notice(d,'Gagal mengubah anggaran: $e');}
          },child:const LText('Simpan'))]));
  }
  Future<void> _addBudget()async{
    if(!widget.store.canEdit){notice(context,'Viewer tidak dapat menambah anggaran.');return;}
    var selected=SakuinStore.categories.first;
    final ctrl=TextEditingController();
    await showDialog<void>(context:context,builder:(d)=>StatefulBuilder(builder:(d,update)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
        title:const LText('Tambah Anggaran'),content:Column(mainAxisSize:MainAxisSize.min,children:[
          DropdownButtonFormField<String>(value:selected,isExpanded:true,
              items:SakuinStore.categories.map((c)=>DropdownMenuItem(value:c,
                  child:LText(c,style:const TextStyle(fontSize:12)))).toList(),
              onChanged:(c){if(c!=null)update(()=>selected=c);}),
          const SizedBox(height:10),FlatField(label:'Batas nominal',controller:ctrl,numeric:true),
        ]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const LText('Batal')),
          TextButton(onPressed:()async{
            try {await widget.store.setBudget(selected,amountOf(ctrl.text));
            if(d.mounted)Navigator.pop(d);
            }catch(e){if(d.mounted)notice(d,'Gagal menyimpan anggaran: $e');}
          },child:const LText('Simpan'))])));
  }
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Column(children:[
    ScreenHeader(title:'Smart Budget',subtitle:'Pantau saldo dan batas pengeluaran',back:true),
    Expanded(child:AnimatedBuilder(animation:widget.store,builder:(context,_) {
      final s=widget.store,now=DateTime.now(),spent=s.expenseFor(now),income=s.incomeFor(now);
      final limits=s.totalBudgetLimit;
      final used=s.budgetedSpend(now);
      final remaining=s.budgetRemaining(now);
      final exceeded=s.exceededBudgets(now);
      final utilization=limits==0?0.0:(used/limits).clamp(0.0,1.0).toDouble();
      return ListView(padding:const EdgeInsets.fromLTRB(16,4,16,26),children:[
        FinanceHero(label:'Saldo tersedia di semua rekening',value:money(s.totalBalance),
            detail:'${s.accounts.length} rekening aktif',icon:Icons.account_balance_wallet_outlined),
        if(!s.canEdit)...[const SizedBox(height:10),const ReadOnlyBanner()],
        const SizedBox(height:12),SakuinCard(color:kYellowSoft,child:Row(children:[
          const Icon(Icons.warning_amber_rounded,color:kOrange,size:22),const SizedBox(width:10),
          Expanded(child:LText(limits<=0?'Tetapkan batas anggaran agar pengeluaran terpantau.':
          exceeded.isNotEmpty?'${tr(exceeded.first.category)} melebihi batas ${money(exceeded.first.excess)}.':
          remaining<0?'Pengeluaran berkategori anggaran melebihi batas gabungan ${money(-remaining)}.':
          'Sisa anggaran kategori yang diatur: ${money(remaining)}.',
              style:const TextStyle(fontSize:10,color:kText,fontWeight:FontWeight.w600))),
        ])),const SizedBox(height:9),
        if(limits>0)SakuinCard(color:kWhite,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          LText('Total batas kategori: ${money(limits)}',style:const TextStyle(fontSize:10,color:kText)),
          LText('Terpakai di kategori beranggaran: ${money(used)}',style:const TextStyle(fontSize:10,color:kText)),
          LText('Selisih batas - terpakai: ${money(remaining)}',style:const TextStyle(fontSize:10,fontWeight:FontWeight.w800,color:kBlueDark)),
          const SizedBox(height:5),const CaptionText('Transaksi pada kategori tanpa batas tidak dihitung dalam sisa anggaran.'),
        ])),const SizedBox(height:17),
        Row(children:[const Expanded(child:LText('Anggaran per Kategori',
            style:TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:kText))),
          if(widget.store.canEdit)TextButton(onPressed:_addBudget,child:const LText('Edit batas +',style:TextStyle(fontSize:10,color:kInk)))]),
        const SizedBox(height:6),
        if(s.budgets.isEmpty)const SakuinCard(child:CaptionText('Belum ada batas anggaran. Tambahkan batas untuk setiap kategori.')),
        for(final b in s.budgets.entries)Padding(padding:const EdgeInsets.only(bottom:9),
            child:InkWell(onTap:widget.store.canEdit?()=>editLimit(b.key):null,child:SakuinCard(child:Column(
                crossAxisAlignment:CrossAxisAlignment.start,children:[
              Row(children:[CategoryGlyph(b.key,size:30),const SizedBox(width:9),
                Expanded(child:LText(b.key,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w800,color:kText))),
                LText(b.value<=0?'—':'${(100*s.spent(b.key,now)/b.value).round()}%',
                    style:const TextStyle(fontSize:10,color:kMute,fontWeight:FontWeight.w700))]),
              const SizedBox(height:9),ClipRRect(borderRadius:BorderRadius.circular(12),child:LinearProgressIndicator(
                  value:b.value<=0?0:(s.spent(b.key,now)/b.value).clamp(0.0,1.0).toDouble(),
                  backgroundColor:kGray,minHeight:8,
                  color:s.spent(b.key,now)>b.value?kNegative:const Color(0xFF119B83))),
              const SizedBox(height:7),Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
                Expanded(child:LText('Terpakai ${money(s.spent(b.key,now))}',style:const TextStyle(fontSize:9,color:kMute))),
                LText('Limit ${money(b.value)}',style:const TextStyle(fontSize:9,color:kMute)),
              ]),
            ])))),
        const SizedBox(height:13),
        const LText('Simulasi Tahap Penghematan',style:TextStyle(fontSize:13,fontWeight:FontWeight.w800,color:kText)),
        const SizedBox(height:7),SakuinCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const LText('Contoh jika pengeluaran turun 10%',style:TextStyle(fontSize:11,fontWeight:FontWeight.w700)),
          const SizedBox(height:10),LText('Penghematan potensial: ${money((spent*.1).round())}',
              style:const TextStyle(color:kPositive,fontSize:12,fontWeight:FontWeight.w800)),
          const SizedBox(height:5),LText('Perkiraan pengeluaran: ${money((spent*.9).round())}',
              style:const TextStyle(color:kMute,fontSize:10)),
          const SizedBox(height:8),const CaptionText('Simulasi matematis, bukan prediksi transaksi otomatis.'),
        ])),const SizedBox(height:10),
        SakuinCard(color:exceeded.isNotEmpty?kPinkSoft:kMint,child:Row(children:[
          Icon(exceeded.isNotEmpty?Icons.warning_amber_outlined:Icons.check_circle_outline,
              color:exceeded.isNotEmpty?kNegative:kPositive),
          const SizedBox(width:8),Expanded(child:LText(
              exceeded.isNotEmpty?'${exceeded.length} kategori melewati batas. Pemakaian gabungan ${(utilization*100).round()}%.':
              'Pemakaian anggaran: ${(utilization*100).round()}% · Pemasukan bulan ini ${money(income)}',
              style:const TextStyle(fontSize:10)))])),
      ]);
    })),
  ])));
}


class InsightPage extends StatelessWidget {const InsightPage({required this.store,super.key});final SakuinStore store;
@override Widget build(BuildContext context){
  final now=DateTime.now(),income=store.incomeFor(now),expense=store.expenseFor(now),diff=income-expense;
  final exceeded=store.exceededBudgets(now);
  final expByCat=<String,int>{};
  for(final e in store.entries.where((e)=>e.kind=='expense'&&e.time.month==now.month&&e.time.year==now.year)){
    expByCat[e.category]=(expByCat[e.category]??0)+e.amount;
  }
  final rank=expByCat.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
  final top=rank.isNotEmpty?rank.first:null;
  final weekly=[0,0,0,0];
  for(final e in store.entries.where((e)=>e.kind=='expense'&&e.time.month==now.month&&e.time.year==now.year)){
    weekly[min(3,(e.time.day-1)~/7)]+=e.amount;
  }
  final maxWeek=weekly.reduce(max);
  return Scaffold(body:SafeArea(child:Column(children:[
    ScreenHeader(title:'Spending Insight',subtitle:'Analisis & evaluasi keuangan',back:true),
    Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(16,7,16,22),children:[
      Row(children:[const CaptionText('Ringkasan bulan ini'),const Spacer(),
        const Icon(Icons.calendar_today_outlined,size:14),const SizedBox(width:6),
        LText(monthText(now),style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700))]),
      const SizedBox(height:10),FinanceHero(label:'Total saldo tersedia',value:money(store.totalBalance),detail:'Ringkasan bulan berjalan',icon:Icons.insights_outlined),
      const SizedBox(height:12),SakuinCard(child:Column(children:[
        Row(children:[Expanded(child:_metric('Pemasukan bulanan',money(income))),
          Expanded(child:_metric('Pengeluaran bulanan',money(expense)))]),
        const Divider(height:17,color:kLine),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          const CaptionText('Selisih pemasukan dan pengeluaran'),
          LText(money(diff),style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800)),
        ]),
      ])),const SizedBox(height:12),SakuinCard(color:kWhite,border:true,child:Column(
          crossAxisAlignment:CrossAxisAlignment.start,children:[
        const LText('Tren pengeluaran',style:TextStyle(fontSize:13,fontWeight:FontWeight.w700)),
        const SizedBox(height:5),const CaptionText('Mingguan · berdasarkan transaksi tersimpan'),
        const SizedBox(height:14),SizedBox(height:92,child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
          for(var i=0;i<4;i++)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:9),
              child:Column(mainAxisAlignment:MainAxisAlignment.end,children:[
                LText(weekly[i]==0?'0':money(weekly[i]),style:const TextStyle(fontSize:8,color:kMute),maxLines:1),
                const SizedBox(height:4),Container(height:maxWeek==0?6.0:max(6.0,50.0*weekly[i]/maxWeek),
                    color:i==3?kPositive:kOrange),
                const SizedBox(height:5),LText(['1–7','8–14','15–21','22+'][i],style:const TextStyle(fontSize:9,color:kMute)),
              ]))),
        ])),
      ])),const SizedBox(height:12),
      SakuinCard(color:kWhite,border:true,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const LText('Target tabungan',style:TextStyle(fontWeight:FontWeight.w700,fontSize:13)),
        const SizedBox(height:6),const CaptionText('Target referensi: Rp3.000.000'),const SizedBox(height:7),
        ClipRRect(borderRadius:BorderRadius.circular(5),child:LinearProgressIndicator(
            value:diff<=0?0:(diff/3000000).clamp(0.0,1.0).toDouble(),minHeight:8,color:kPositive,backgroundColor:kLine)),
        const SizedBox(height:6),LText(diff>=3000000?'Target tabungan bulan ini memungkinkan.':'Target tabungan belum tercapai.',
            style:const TextStyle(fontSize:11)),
      ])),const SizedBox(height:12),
      SakuinCard(color:kWhite,border:true,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Icon(Icons.check_circle_outline,size:18,color:kTeal),const SizedBox(width:6),
          Expanded(child:LText(diff>=0?'Positif · Arus kas masih sehat':'Peringatan · Pengeluaran melampaui pemasukan',
              style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800)))]),
        const SizedBox(height:8),LText(diff>=0?
        'Pemasukan masih menutup pengeluaran tercatat. Evaluasi kebutuhan agar uang tetap terkendali.':
        'Kurangi pengeluaran yang dapat ditunda agar kondisi keuangan membaik.',
            style:const TextStyle(fontSize:11)),
      ])),const SizedBox(height:12),
      if(store.budgetAlerts && exceeded.isNotEmpty)...[
        SakuinCard(color:kPinkSoft,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Row(children:[Icon(Icons.warning_amber_rounded,color:kNegative,size:20),
            SizedBox(width:7),Expanded(child:LText('Kategori melewati anggaran',
                style:TextStyle(fontSize:12,fontWeight:FontWeight.w800,color:kNegative)))]),
          const SizedBox(height:7),
          for(final b in exceeded)Padding(padding:const EdgeInsets.only(bottom:4),child:
          LText('${tr(b.category)}: ${money(b.spent)} / ${money(b.limit)} · ${tr('Lebih')} ${money(b.excess)}',
              style:const TextStyle(fontSize:10,color:kText))),
          const CaptionText('Pengingat tersedia di dalam aplikasi, bukan notifikasi push.'),
        ])),const SizedBox(height:12),
      ],
      SakuinCard(color:kWhite,border:true,
          child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            const Row(children:[Icon(Icons.warning_amber_outlined,size:18,color:kTeal),SizedBox(width:7),
              LText('Kategori pengeluaran terbesar',style:TextStyle(fontWeight:FontWeight.w700,fontSize:12))]),
            const SizedBox(height:8),LText(top==null?'Belum ada transaksi pengeluaran':
            '${tr(top.key)} · ${money(top.value)}',style:const TextStyle(fontSize:12)),
            const SizedBox(height:6),const CaptionText('Analisis berdasarkan transaksi yang dicatat, bukan model AI generatif.'),
          ])),
    ])),
  ])));
}
Widget _metric(String label,String v)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  CaptionText(label),const SizedBox(height:4),LText(v,style:const TextStyle(fontSize:14,fontWeight:FontWeight.w800)),
]);
}

