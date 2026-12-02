part of 'main.dart';

// ================================
// Bagian: widgets/shared_widgets.dart
// ================================
class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.text,{required this.onTap,this.outline=false,this.icon,super.key});
  final String text;final VoidCallback? onTap;final bool outline;final IconData? icon;
  @override Widget build(BuildContext context)=>SizedBox(width:double.infinity,height:46,
    child:OutlinedButton(onPressed:onTap,
      style:OutlinedButton.styleFrom(backgroundColor:outline?kWhite:kInk,
        foregroundColor:outline?kInk:kWhite,disabledForegroundColor:kMute,
        side:BorderSide(color:outline?kLine:kInk),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),
        padding:const EdgeInsets.symmetric(horizontal:12)),
      child:Row(mainAxisAlignment:MainAxisAlignment.center,mainAxisSize:MainAxisSize.min,children:[
        if(icon!=null)...[Icon(icon,size:16),const SizedBox(width:7)],
        Text(tr(text),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:12)),
      ]),
    ));
}
class SakuinCard extends StatelessWidget {
  const SakuinCard({required this.child,this.color=kWhite,this.padding=14,this.border=false,super.key});
  final Widget child;final Color color;final double padding;final bool border;
  @override Widget build(BuildContext context)=>Container(
    padding:EdgeInsets.all(padding),
    decoration:BoxDecoration(color:color,borderRadius:BorderRadius.circular(14),
      border:border?Border.all(color:kLine):null,
      boxShadow:color==kWhite?[BoxShadow(color:kBlueDark.withOpacity(.045),blurRadius:16,offset:const Offset(0,5))]:null),
    child:child);
}
class WalletMark extends StatelessWidget {
  const WalletMark({this.size=60,super.key});final double size;
  @override Widget build(BuildContext context)=>Container(width:size,height:size,
    decoration:BoxDecoration(color:const Color(0xFFDFECFF),borderRadius:BorderRadius.circular(size*.25)),
    child:Icon(Icons.account_balance_wallet_rounded,size:size*.53,color:kBlueDark));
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
        Text(tr(title),style:TextStyle(fontSize:17,fontWeight:FontWeight.w800,color:Theme.of(context).brightness==Brightness.dark?Colors.white:kText,letterSpacing:-.3)),
        if(subtitle.isNotEmpty)...[const SizedBox(height:2),Text(subtitle,
          style:const TextStyle(fontSize:10,color:kMute))],
      ])),
      if(store!=null)CircleAvatar(radius:17,backgroundColor:kBlueDark,
        child:Text(store!.accountInitials,style:const TextStyle(color:kWhite,fontSize:10,fontWeight:FontWeight.w700))),
    ]));
}
class FinanceHero extends StatelessWidget {
  const FinanceHero({required this.label,required this.value,this.detail='',this.icon=Icons.account_balance_wallet_rounded,super.key});
  final String label,value,detail;final IconData icon;
  @override Widget build(BuildContext context)=>Container(width:double.infinity,
    padding:const EdgeInsets.all(18),
    decoration:BoxDecoration(borderRadius:BorderRadius.circular(15),
      gradient:const LinearGradient(colors:[kBlueDark,kInk,kBlueLight],begin:Alignment.topLeft,end:Alignment.bottomRight),
      boxShadow:[BoxShadow(color:kInk.withOpacity(.14),blurRadius:20,offset:const Offset(0,8))]),
    child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(label,style:const TextStyle(fontSize:10,color:Colors.white70)),
      const SizedBox(height:9),FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,
        child:Text(value,style:const TextStyle(fontSize:25,color:kWhite,fontWeight:FontWeight.w800))),
      if(detail.isNotEmpty)...[const SizedBox(height:8),Text(detail,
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
    return Container(height:size,width:size,
      decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(11)),
      child:Icon(icon,color:color,size:size*.52));
  }
}

class CaptionText extends StatelessWidget {const CaptionText(this.value,{super.key});final String value;
@override Widget build(BuildContext context)=>Text(tr(value),style:const TextStyle(color:kMute,fontSize:11));}
class FieldLabel extends StatelessWidget {const FieldLabel(this.text,{super.key});final String text;
@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:5),
    child:Text(tr(text),style:const TextStyle(fontSize:11,color:kMute)));}
class FlatField extends StatelessWidget {
  const FlatField({required this.label,required this.controller,this.hint='',this.numeric=false,this.lines=1,super.key});
  final String label,hint;final TextEditingController controller;final bool numeric;final int lines;
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    FieldLabel(label),TextField(controller:controller,maxLines:lines,
        keyboardType:numeric?TextInputType.number:TextInputType.text,
        inputFormatters:numeric?const [RupiahInputFormatter()]:null,
        style:const TextStyle(fontSize:14,color:kText),decoration:InputDecoration(hintText:hint)),
  ]);
}
void notice(BuildContext context,String text) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text)));
}
void openPage(BuildContext context,Widget child) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>child));
}

class PeriodStrip extends StatelessWidget {
  const PeriodStrip({required this.selected,required this.onSelect,super.key});
  final int selected;final ValueChanged<int> onSelect;
  @override Widget build(BuildContext context)=>Row(children:[
    Container(decoration:BoxDecoration(color:kGray,borderRadius:BorderRadius.circular(24),border:Border.all(color:kLine)),
        child:Row(children:[_chip('Harian',0),_chip('Bulanan',1)])),
    const Spacer(),const Icon(Icons.calendar_today_outlined,size:13),const SizedBox(width:5),
    Text(selected==0?dateText(DateTime.now()):monthText(DateTime.now()),
        style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700)),
    const Icon(Icons.keyboard_arrow_down,size:15),
  ]);
  Widget _chip(String s,int index)=>InkWell(onTap:()=>onSelect(index),child:Container(
      padding:const EdgeInsets.symmetric(horizontal:12,vertical:7),
      decoration:BoxDecoration(color:selected==index?kBlueTint:Colors.transparent,borderRadius:BorderRadius.circular(25)),
      child:Text(s,style:TextStyle(fontSize:10,color:selected==index?kInk:kMute,
          fontWeight:selected==index?FontWeight.w700:FontWeight.w400))));
}
class ActionRow extends StatelessWidget {
  const ActionRow({required this.icon,required this.title,required this.subtitle,required this.onTap,super.key});
  final IconData icon;final String title,subtitle;final VoidCallback onTap;
  @override Widget build(BuildContext context)=>InkWell(onTap:onTap,child:SakuinCard(
    color:kWhite,border:true,child:Row(children:[
    Icon(icon,color:kInk,size:21),const SizedBox(width:10),
    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12)),
      Text(tr(subtitle),style:const TextStyle(fontSize:10,color:kMute)),
    ])),const Icon(Icons.chevron_right,size:19),
  ]),
  ));
}
class EntryRow extends StatelessWidget {
  const EntryRow({required this.store,required this.entry,super.key});
  final SakuinStore store;final PocketEntry entry;
  @override Widget build(BuildContext context){
    final income=entry.kind=='income',transfer=entry.kind=='transfer';
    return InkWell(onTap:(){
      if(entry.kind=='income'||entry.kind=='expense') {
        openPage(context,TransactionFormPage(store:store,editing:entry));
      } else notice(context,'Rincian pindah saldo dan hutang/piutang dapat dilihat di rekening terkait.');
    },child:Padding(padding:const EdgeInsets.symmetric(vertical:9),child:Row(children:[
      CategoryGlyph(income?'Pemasukan':transfer?'Pindah Saldo':entry.category,size:37),
      const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(entry.title,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w800,color:kText),
          maxLines:1,overflow:TextOverflow.ellipsis),
        const SizedBox(height:3),Text('${entry.category} · ${dateText(entry.time)}',
          style:const TextStyle(fontSize:9,color:kMute),maxLines:1,overflow:TextOverflow.ellipsis),
      ])),if(entry.hasReceipt) IconButton(
        tooltip:'Lihat struk',icon:const Icon(Icons.receipt_long_outlined,color:kInk,size:19),
        onPressed:() async {
          try {
            final data=await store.receiptImage(entry.id);
            if (!context.mounted) return;
            await showDialog<void>(context:context,builder:(dialog)=>AlertDialog(
              title:const Text('Foto Struk'),
              content:Image.memory(data,fit:BoxFit.contain),
              actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const Text('Tutup'))],
            ));
          } catch(e) {if(context.mounted)notice(context,'Tidak dapat membuka struk: $e');}
        },
      ),const SizedBox(width:7),Text('${income?'+':transfer?'':'-'}${money(entry.amount)}',
        style:TextStyle(fontSize:10,fontWeight:FontWeight.w800,
          color:income?kPositive:transfer?kInk:kText)),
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
        child:Text(options[i],style:TextStyle(fontSize:11,color:selected==i?kInk:kMute,
            fontWeight:selected==i?FontWeight.w700:FontWeight.w400)))))]),
  );
}
class AccountPicker extends StatelessWidget {
  const AccountPicker({required this.store,required this.value,required this.onChange,super.key});
  final SakuinStore store;final String value;final ValueChanged<String> onChange;
  @override Widget build(BuildContext context)=>DropdownButtonFormField<String>(
      value:store.accounts.any((a)=>a.id==value)?value:null,
      isExpanded:true,icon:const Icon(Icons.keyboard_arrow_down,size:17),
      style:const TextStyle(fontSize:12,color:kInk),
      decoration:const InputDecoration(contentPadding:EdgeInsets.symmetric(horizontal:9,vertical:11)),
      items:store.accounts.map((a)=>DropdownMenuItem(value:a.id,child:Text(a.name,overflow:TextOverflow.ellipsis))).toList(),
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
        child:Text(options[i],style:TextStyle(fontSize:11,color:active==i?kInk:kMute,
            fontWeight:active==i?FontWeight.w700:FontWeight.w400))))]),
  );
}
class MiniShortcut extends StatelessWidget {
  const MiniShortcut({required this.icon,required this.title,required this.subtitle,required this.onTap,super.key});
  final IconData icon;final String title,subtitle;final VoidCallback onTap;
  @override Widget build(BuildContext context)=>InkWell(onTap:onTap,child:SakuinCard(
      color:kWhite,border:true,padding:10,child:Row(children:[
    Icon(icon,size:19),const SizedBox(width:5),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700),maxLines:1,overflow:TextOverflow.ellipsis),
      Text(subtitle,style:const TextStyle(fontSize:9,color:kMute),maxLines:1,overflow:TextOverflow.ellipsis),
    ])),const Icon(Icons.chevron_right,size:13),
  ])));
}

