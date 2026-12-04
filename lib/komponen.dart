part of 'main.dart';


class SakuinBrand extends StatelessWidget {
  const SakuinBrand({this.compact=false,super.key});
  final bool compact;
  @override Widget build(BuildContext context)=>Row(mainAxisSize:MainAxisSize.min,children:[
    Image.asset('assets/branding/sakuin_mark.png',width:compact?39:62,height:compact?39:62,fit:BoxFit.contain),
    const SizedBox(width:5),LText('SAKUIN',style:TextStyle(color:kBlueDark,
        fontSize:compact?18:25,fontWeight:FontWeight.w900,letterSpacing:.3)),
  ]);
}
class ReadOnlyBanner extends StatelessWidget {
  const ReadOnlyBanner({super.key});
  @override Widget build(BuildContext context)=>SakuinCard(color:kBlueTint,child:const Row(children:[
    Icon(Icons.visibility_outlined,color:kBlueDark,size:20),SizedBox(width:10),
    Expanded(child:LText('Mode Viewer • Hanya melihat data. Untuk mengubah transaksi, minta akses Editor kepada Owner.',
        style:TextStyle(fontSize:11,color:kBlueDark,fontWeight:FontWeight.w600))),
  ]));
}
class ReadOnlyPage extends StatelessWidget {
  const ReadOnlyPage({required this.title,super.key});
  final String title;
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Column(children:[
    ScreenHeader(title:title,back:true),const Padding(padding:EdgeInsets.all(18),child:ReadOnlyBanner()),
  ])));
}
String? accountBrandAsset(String name){
  final n=name.trim().toLowerCase();
  if(n=='bca'||n.startsWith('bca '))return 'assets/rekening/bca.png';
  if(n=='bri'||n.startsWith('bri '))return 'assets/rekening/bri.png';
  if(n=='mandiri'||n.startsWith('mandiri '))return 'assets/rekening/mandiri.png';
  if(n=='dana'||n.startsWith('dana '))return 'assets/rekening/dana.png';
  if(n=='ovo'||n.startsWith('ovo '))return 'assets/rekening/ovo.png';
  if(n.contains('merchant'))return 'assets/rekening/merchant.png';
  if(n=='tunai'||n=='cash'||n.startsWith('tunai '))return 'assets/rekening/tunai.png';
  return null;
}
String accountTypeLabel(String name){
  final n=name.toLowerCase();
  if(n.contains('tunai')||n=='cash')return 'Tunai';
  if(n.contains('dana')||n.contains('ovo')||n.contains('gopay')||n.contains('shopeepay'))return 'E-Wallet';
  if(n.contains('merchant'))return 'Akun Merchant';
  return 'Rekening Bank';
}
class AccountBrandIcon extends StatelessWidget {
  const AccountBrandIcon(this.name,{this.size=42,super.key});
  final String name;final double size;
  @override Widget build(BuildContext context){
    final path=accountBrandAsset(name);
    final bg=name.toLowerCase().contains('ovo')?const Color(0xFFF0EAFE):kBlueTint;
    return Container(width:size,height:size,padding:EdgeInsets.all(size*.13),
        decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(size*.26)),
        child:path!=null?Image.asset(path,fit:BoxFit.contain):Icon(
            name.toLowerCase().contains('gopay')?Icons.account_balance_wallet_outlined:Icons.account_balance_outlined,
            color:kInk,size:size*.56));
  }
}
String? categoryAsset(String name){
  final c=name.toLowerCase();
  if(c.contains('makan'))return 'assets/kategori/makanan.png';
  if(c.contains('belanja'))return 'assets/kategori/belanja.png';
  if(c.contains('hadiah'))return 'assets/kategori/hadiah.png';
  if(c.contains('donasi'))return 'assets/kategori/donasi.png';
  if(c.contains('investasi'))return 'assets/kategori/investasi.png';
  if(c.contains('kesehatan'))return 'assets/kategori/kesehatan.png';
  if(c.contains('liburan'))return 'assets/kategori/liburan.png';
  if(c.contains('pajak'))return 'assets/kategori/pajak.png';
  if(c.contains('pembayaran'))return 'assets/kategori/pembayaran.png';
  if(c.contains('bisnis'))return 'assets/kategori/bisnis.png';
  if(c.contains('rumah'))return 'assets/kategori/rumah.png';
  if(c.contains('tagihan'))return 'assets/kategori/tagihan.png';
  if(c.contains('transport'))return 'assets/kategori/transportasi.png';
  if(c.contains('biaya admin'))return 'assets/kategori/biaya_admin.png';
  return null;
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.text,{required this.onTap,this.outline=false,this.icon,super.key});
  final String text;final VoidCallback? onTap;final bool outline;final IconData? icon;
  @override Widget build(BuildContext context)=>SizedBox(width:double.infinity,height:48,
      child:OutlinedButton(onPressed:onTap,
        style:OutlinedButton.styleFrom(backgroundColor:outline?kWhite:kInk,
            foregroundColor:outline?kInk:kWhite,disabledForegroundColor:kMute,
            side:BorderSide(color:outline?kLine:kInk),
            shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13)),
            padding:const EdgeInsets.symmetric(horizontal:12)),
        child:Row(mainAxisAlignment:MainAxisAlignment.center,mainAxisSize:MainAxisSize.min,children:[
          if(icon!=null)...[Icon(icon,size:16),const SizedBox(width:7)],
          LText(tr(text),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:12)),
        ]),
      ));
}
class SakuinCard extends StatelessWidget {
  const SakuinCard({required this.child,this.color=kWhite,this.padding=14,this.border=false,super.key});
  final Widget child;final Color color;final double padding;final bool border;
  @override Widget build(BuildContext context)=>Container(
      padding:EdgeInsets.all(padding),
      decoration:BoxDecoration(color:color,borderRadius:BorderRadius.circular(17),
          border:border?Border.all(color:kLine):null,
          boxShadow:color==kWhite?[BoxShadow(color:kBlueDark.withValues(alpha:.07),blurRadius:20,offset:const Offset(0,7))]:null),
      child:child);
}
class WalletMark extends StatelessWidget {
  const WalletMark({this.size=60,super.key});final double size;
  @override Widget build(BuildContext context)=>Image.asset(
      'assets/branding/sakuin_mark.png',width:size,height:size,fit:BoxFit.contain);
}
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({required this.title,this.subtitle='',this.back=false,this.store,this.horizontalPadding=16,super.key});
  final String title,subtitle;final bool back;final SakuinStore? store;final double horizontalPadding;
  @override Widget build(BuildContext context)=>Padding(
      padding:EdgeInsets.fromLTRB(horizontalPadding,14,horizontalPadding,15),
      child:Row(children:[
        if(back)...[InkWell(onTap:()=>Navigator.of(context).maybePop(),
            child:const Padding(padding:EdgeInsets.only(right:12),child:Icon(Icons.chevron_left,size:25,color:kText)))],
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          LText(tr(title),style:TextStyle(fontSize:17,fontWeight:FontWeight.w800,color:Theme.of(context).brightness==Brightness.dark?Colors.white:kText,letterSpacing:-.3)),
          if(subtitle.isNotEmpty)...[const SizedBox(height:2),LText(subtitle,
              style:const TextStyle(fontSize:10,color:kMute))],
        ])),
        if(store!=null)CircleAvatar(radius:17,backgroundColor:kBlueDark,
            child:LText(store!.accountInitials,style:const TextStyle(color:kWhite,fontSize:10,fontWeight:FontWeight.w700))),
      ]));
}
class FinanceHero extends StatelessWidget {
  const FinanceHero({required this.label,required this.value,this.detail='',this.icon=Icons.account_balance_wallet_rounded,super.key});
  final String label,value,detail;final IconData icon;
  @override Widget build(BuildContext context)=>Container(width:double.infinity,
      padding:const EdgeInsets.all(18),
      decoration:BoxDecoration(borderRadius:BorderRadius.circular(18),
          gradient:const LinearGradient(colors:[kBlueDark,kInk,kBlueLight],begin:Alignment.topLeft,end:Alignment.bottomRight),
          boxShadow:[BoxShadow(color:kInk.withValues(alpha:.16),blurRadius:22,offset:const Offset(0,9))]),
      child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        LText(label,style:const TextStyle(fontSize:10,color:Colors.white70)),
        const SizedBox(height:9),FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,
            child:Text(value,style:const TextStyle(fontSize:25,color:kWhite,fontWeight:FontWeight.w800))),
        if(detail.isNotEmpty)...[const SizedBox(height:8),LText(detail,
            style:const TextStyle(fontSize:10,color:Colors.white70))],
      ])),const SizedBox(width:10),Container(padding:const EdgeInsets.all(11),
          decoration:BoxDecoration(color:Colors.white.withOpacity(.13),borderRadius:BorderRadius.circular(12)),
          child:Icon(icon,color:Colors.white,size:31))]));
}
class CategoryGlyph extends StatelessWidget {
  const CategoryGlyph(this.category,{this.size=36,super.key});
  final String category;final double size;
  @override Widget build(BuildContext context){
    final c=category.toLowerCase();
    Color color=kInk;Color bg=kBlueTint;IconData icon=Icons.wallet_outlined;
    if(c.contains('makan')){color=kOrange;bg=kYellowSoft;icon=Icons.restaurant_outlined;}
    else if(c.contains('transport')){color=kTeal;bg=kMint;icon=Icons.directions_bus_outlined;}
    else if(c.contains('hiburan')){color=kPurple;bg=const Color(0xFFF0E9FF);icon=Icons.celebration_outlined;}
    else if(c.contains('tagihan')){color=kInk;bg=kBlueTint;icon=Icons.calendar_month_outlined;}
    else if(c.contains('belanja')){color=kPositive;bg=kMint;icon=Icons.shopping_cart_outlined;}
    else if(c.contains('kesehatan')){color=kNegative;bg=kPinkSoft;icon=Icons.favorite_border;}
    else if(c.contains('pendidikan')){color=kPurple;bg=const Color(0xFFF0E9FF);icon=Icons.school_outlined;}
    else if(c.contains('donasi')){color=kNegative;bg=kPinkSoft;icon=Icons.volunteer_activism_outlined;}
    else if(c.contains('pemasukan')){color=kPositive;bg=kMint;icon=Icons.savings_outlined;}
    else if(c.contains('transfer')||c.contains('pindah')){color=kInk;bg=kBlueTint;icon=Icons.swap_horiz;}
    final path=categoryAsset(category);
    return Container(height:size,width:size,padding:EdgeInsets.all(path==null?0:4),
        decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(11)),
        child:path==null?Icon(icon,color:color,size:size*.52):Image.asset(path,fit:BoxFit.contain));
  }
}

class CaptionText extends StatelessWidget {const CaptionText(this.value,{super.key});final String value;
@override Widget build(BuildContext context)=>LText(tr(value),style:const TextStyle(color:kMute,fontSize:11));}
class FieldLabel extends StatelessWidget {const FieldLabel(this.text,{super.key});final String text;
@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:5),
    child:LText(tr(text),style:const TextStyle(fontSize:11,color:kMute)));}
class FlatField extends StatelessWidget {
  const FlatField({required this.label,required this.controller,this.hint='',this.numeric=false,this.lines=1,super.key});
  final String label,hint;final TextEditingController controller;final bool numeric;final int lines;
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    FieldLabel(label),TextField(controller:controller,maxLines:lines,
        keyboardType:numeric?TextInputType.number:TextInputType.text,
        inputFormatters:numeric?const [RupiahInputFormatter()]:null,
        style:const TextStyle(fontSize:14,color:kText),decoration:InputDecoration(hintText:tr(hint))),
  ]);
}
void notice(BuildContext context,String text) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:LText(text)));
}
void openPage(BuildContext context,Widget child) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>child));
}

class PeriodStrip extends StatelessWidget {
  const PeriodStrip({required this.selected,required this.onSelect,
    required this.date,required this.onPickDate,super.key});
  final int selected;
  final DateTime date;
  final ValueChanged<int> onSelect;
  final VoidCallback onPickDate;
  @override Widget build(BuildContext context)=>Row(children:[
    Container(decoration:BoxDecoration(color:kGray,borderRadius:BorderRadius.circular(24),border:Border.all(color:kLine)),
        child:Row(children:[_chip('Harian',0),_chip('Bulanan',1)])),
    const Spacer(),
    Flexible(child:InkWell(
        onTap:onPickDate,
        borderRadius:BorderRadius.circular(10),
        child:Padding(padding:const EdgeInsets.symmetric(vertical:8,horizontal:3),
            child:Row(mainAxisSize:MainAxisSize.min,children:[
              const Icon(Icons.calendar_month_outlined,size:16),
              const SizedBox(width:5),
              Flexible(child:LText(selected==0?dateText(date):monthText(date),
                  style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700),
                  maxLines:1,overflow:TextOverflow.ellipsis)),
              const Icon(Icons.keyboard_arrow_down,size:16),
            ])))),
  ]);
  Widget _chip(String s,int index)=>InkWell(onTap:()=>onSelect(index),child:Container(
      padding:const EdgeInsets.symmetric(horizontal:12,vertical:7),
      decoration:BoxDecoration(color:selected==index?kBlueTint:Colors.transparent,borderRadius:BorderRadius.circular(25)),
      child:LText(s,style:TextStyle(fontSize:10,color:selected==index?kInk:kMute,
          fontWeight:selected==index?FontWeight.w700:FontWeight.w400))));
}
class ActionRow extends StatelessWidget {
  const ActionRow({required this.icon,required this.title,required this.subtitle,required this.onTap,super.key});
  final IconData icon;final String title,subtitle;final VoidCallback onTap;
  @override Widget build(BuildContext context)=>InkWell(onTap:onTap,child:SakuinCard(
    color:kWhite,border:true,child:Row(children:[
    Container(width:38,height:38,decoration:BoxDecoration(color:kBlueTint,
        borderRadius:BorderRadius.circular(11)),child:Icon(icon,color:kInk,size:21)),const SizedBox(width:10),
    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      LText(title,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12)),
      LText(tr(subtitle),style:const TextStyle(fontSize:10,color:kMute)),
    ])),const Icon(Icons.chevron_right,size:19),
  ]),
  ));
}
class EntryRow extends StatelessWidget {
  const EntryRow({required this.store,required this.entry,this.hideAmount=false,super.key});
  final SakuinStore store;final PocketEntry entry;
  final bool hideAmount;
  @override Widget build(BuildContext context){
    final income=entry.kind=='income',transfer=entry.kind=='transfer';
    return InkWell(onTap:(){
      if(store.isViewer){
        showDialog<void>(context:context,builder:(dialog)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
          title:const LText('Rincian Transaksi'),
          content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(entry.title,style:const TextStyle(fontWeight:FontWeight.w700)),
            const SizedBox(height:10),LText('Nominal: ${money(entry.amount)}'),
            LText('Kategori: ${entry.category}'),
            LText('Tanggal: ${dateText(entry.time)}'),
            LText('Rekening: ${store.accountName(entry.accountId)}'),
            const SizedBox(height:10),const CaptionText('Mode Viewer: transaksi hanya dapat dilihat.'),
          ]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const LText('Tutup'))],
        ));
      } else if(entry.kind=='income'||entry.kind=='expense') {
        openPage(context,TransactionFormPage(store:store,editing:entry));
      } else notice(context,'Rincian pindah saldo dan hutang/piutang dapat dilihat di rekening terkait.');
    },child:Padding(padding:const EdgeInsets.symmetric(vertical:9),child:Row(children:[
      CategoryGlyph(income?'Pemasukan':transfer?'Pindah Saldo':entry.category,size:37),
      const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(entry.title,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w800,color:kText),
            maxLines:1,overflow:TextOverflow.ellipsis),
        const SizedBox(height:3),LText('${tr(entry.category)} · ${dateText(entry.time)}',
            style:const TextStyle(fontSize:9,color:kMute),maxLines:1,overflow:TextOverflow.ellipsis),
      ])),if(entry.hasReceipt) IconButton(
        tooltip:'Lihat struk',icon:const Icon(Icons.receipt_long_outlined,color:kInk,size:19),
        onPressed:() async {
          try {
            final data=await store.receiptImage(entry.id);
            if (!context.mounted) return;
            await showDialog<void>(context:context,builder:(dialog)=>AlertDialog(scrollable:true,insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
              title:const LText('Foto Struk'),
              content:Image.memory(data,fit:BoxFit.contain),
              actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const LText('Tutup'))],
            ));
          } catch(e) {if(context.mounted)notice(context,'Tidak dapat membuka struk: $e');}
        },
      ),const SizedBox(width:7),LText(hideAmount?'Rp••••••':'${income?'+':transfer?'':'-'}${money(entry.amount)}',
          style:TextStyle(fontSize:10,fontWeight:FontWeight.w800,
              color:income?kPositive:transfer?kInk:kNegative)),
    ])));
  }
}

class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({required this.options,required this.selected,required this.onSelect,super.key});
  final List<String> options;final int selected;final ValueChanged<int> onSelect;
  @override Widget build(BuildContext context)=>Container(height:39,padding:const EdgeInsets.all(3),
    decoration:BoxDecoration(color:kWhite,border:Border.all(color:kLine),borderRadius:BorderRadius.circular(24)),
    child:Row(children:[for(var i=0;i<options.length;i++)Expanded(child:InkWell(
        onTap:()=>onSelect(i),child:Container(alignment:Alignment.center,
        decoration:BoxDecoration(color:selected==i?kBlueTint:Colors.transparent,
            borderRadius:BorderRadius.circular(23)),
        child:LText(options[i],maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:11,color:selected==i?kInk:kMute,
            fontWeight:selected==i?FontWeight.w700:FontWeight.w400)))))]),
  );
}
class AccountPicker extends StatelessWidget {
  const AccountPicker({required this.store,required this.value,required this.onChange,super.key});
  final SakuinStore store;final String value;final ValueChanged<String> onChange;
  @override Widget build(BuildContext context)=>DropdownButtonFormField<String>(
      value:store.accounts.any((a)=>a.id==value)?value:null,
      isExpanded:true,isDense:true,icon:const Icon(Icons.keyboard_arrow_down,size:17),
      style:const TextStyle(fontSize:12,color:kInk),
      decoration:const InputDecoration(contentPadding:EdgeInsets.symmetric(horizontal:9,vertical:6)),
      items:store.accounts.map((a)=>DropdownMenuItem(value:a.id,child:Row(children:[
        AccountBrandIcon(a.name,size:22),const SizedBox(width:8),
        Expanded(child:Text(a.name,maxLines:1,overflow:TextOverflow.ellipsis)),
      ]))).toList(),
      onChanged:(v){if(v!=null)onChange(v);});
}

const categoryIcons=<String,IconData>{
  'Makanan & Minuman':Icons.restaurant_outlined,'Belanja Bulanan':Icons.shopping_basket_outlined,
  'Hiburan':Icons.movie_outlined,'Biaya Admin':Icons.account_balance_outlined,
  'Donasi':Icons.favorite_border,'Hadiah':Icons.card_giftcard_outlined,
  'Investasi':Icons.trending_up,'Kesehatan':Icons.favorite_outline,
  'Liburan':Icons.flight_outlined,'Pajak':Icons.receipt_long_outlined,
  'Pembayaran':Icons.credit_card_outlined,'Pendidikan':Icons.school_outlined,
  'Pengeluaran Bisnis':Icons.work_outline,'Perlengkapan Rumah Tangga':Icons.home_outlined,
  'Tagihan Rutin':Icons.alarm_on_outlined,'Transportasi':Icons.directions_bus_outlined,
  'Lainnya':Icons.more_horiz,
};
class SegmentedDisplay extends StatelessWidget {
  const SegmentedDisplay({required this.options,required this.active,super.key});
  final List<String> options;final int active;
  @override Widget build(BuildContext context)=>Container(height:34,
    decoration:BoxDecoration(color:kWhite,border:Border.all(color:kLine),borderRadius:BorderRadius.circular(20)),
    child:Row(children:[for(var i=0;i<options.length;i++)Expanded(child:Container(
        alignment:Alignment.center,decoration:BoxDecoration(color:active==i?kBlueTint:kWhite,
        borderRadius:BorderRadius.circular(18)),
        child:LText(options[i],style:TextStyle(fontSize:11,color:active==i?kInk:kMute,
            fontWeight:active==i?FontWeight.w700:FontWeight.w400))))]),
  );
}
class MiniShortcut extends StatelessWidget {
  const MiniShortcut({required this.icon,required this.title,required this.subtitle,required this.onTap,super.key});
  final IconData icon;final String title,subtitle;final VoidCallback onTap;
  @override Widget build(BuildContext context)=>InkWell(onTap:onTap,child:SakuinCard(
      color:kWhite,border:true,padding:10,child:Row(children:[
    Icon(icon,size:19),const SizedBox(width:5),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      LText(title,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700),maxLines:1,overflow:TextOverflow.ellipsis),
      LText(subtitle,style:const TextStyle(fontSize:9,color:kMute),maxLines:1,overflow:TextOverflow.ellipsis),
    ])),const Icon(Icons.chevron_right,size:13),
  ])));
}

class ManagedDialogControllers extends StatefulWidget {
  const ManagedDialogControllers({required this.controllers,required this.child,super.key});
  final List<ChangeNotifier> controllers;
  final Widget child;
  @override State<ManagedDialogControllers> createState()=>_ManagedDialogControllersState();
}
class _ManagedDialogControllersState extends State<ManagedDialogControllers> {
  @override void dispose(){
    for(final controller in widget.controllers){controller.dispose();}
    super.dispose();
  }
  @override Widget build(BuildContext context)=>widget.child;
}
