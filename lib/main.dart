import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  runApp(const ArisanApp());
}

class ArisanApp extends StatelessWidget {
  const ArisanApp({super.key});
  @override Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, title: 'ArisanKu', theme: ThemeData(primarySwatch: Colors.teal, useMaterial3: true), home: const HomePage());
  }
}

class Member {
  String name; bool paid; bool won;
  Member({required this.name, this.paid=false, this.won=false});
  Map<String,dynamic> toJson()=>{'name':name,'paid':paid,'won':won};
  factory Member.fromJson(Map<String,dynamic> j)=>Member(name:j['name'],paid:j['paid']??false,won:j['won']??false);
}
class Group {
  String name; String freq; int amount; List<Member> members; String? winner;
  Group({required this.name, required this.freq, required this.amount, required this.members, this.winner});
  Map<String,dynamic> toJson()=>{'name':name,'freq':freq,'amount':amount,'members':members.map((e)=>e.toJson()).toList(),'winner':winner};
  factory Group.fromJson(Map<String,dynamic> j)=>Group(name:j['name'],freq:j['freq'],amount:j['amount'],members:(j['members'] as List).map((e)=>Member.fromJson(e)).toList(),winner:j['winner']);
}

class HomePage extends StatefulWidget { const HomePage({super.key}); @override State<HomePage> createState()=>_HomePageState(); }
class _HomePageState extends State<HomePage> {
  List<Group> groups=[]; bool isAdmin=false; RewardedAd? _adminAd; bool _adminAdReady=false;
  @override void initState(){ super.initState(); _load(); _loadAdminAd(); }
  Future<void> _load() async { final p=await SharedPreferences.getInstance(); final s=p.getString('groups'); isAdmin=p.getBool('isAdmin')??false; if(s!=null){ setState(()=>groups=(jsonDecode(s) as List).map((e)=>Group.fromJson(e)).toList()); } }
  Future<void> _save() async { final p=await SharedPreferences.getInstance(); p.setString('groups', jsonEncode(groups.map((e)=>e.toJson()).toList())); p.setBool('isAdmin', isAdmin); }
  void _loadAdminAd(){
    RewardedAd.load(adUnitId: 'ca-app-pub-3940256099942544/5224354917', request: const AdRequest(), rewardedAdLoadCallback: RewardedAdLoadCallback(onAdLoaded: (ad){ _adminAd=ad; _adminAdReady=true; }, onAdFailedToLoad: (e){ _adminAdReady=false; }));
  }
  void _jadiAdmin(){
    if(isAdmin) return;
    if(!_adminAdReady){ ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Iklan lagi loading, tunggu 5 detik lalu coba lagi...'))); _loadAdminAd(); return; }
    _adminAd!.show(onUserEarnedReward: (ad, reward){
      setState(()=>isAdmin=true); _save();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Selamat! Kamu resmi jadi ADMIN!')));
    });
    _adminAd=null; _adminAdReady=false; _loadAdminAd();
  }
  String rupiah(int n)=>'Rp ${n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m)=>'${m[1]}.')}';
  void _addGroup(){
    if(!isAdmin){ _jadiAdmin(); return; }
    final nameC=TextEditingController(); final amtC=TextEditingController(text:'100000'); String freq='Mingguan';
    showDialog(context: context, builder: (_)=>AlertDialog(title: const Text('Buat Grup Baru'), content: Column(mainAxisSize: MainAxisSize.min, children:[ TextField(controller:nameC, decoration: const InputDecoration(labelText:'Nama Grup')), TextField(controller:amtC, keyboardType:TextInputType.number, decoration: const InputDecoration(labelText:'Iuran / orang')) ]), actions:[ TextButton(onPressed:()=>Navigator.pop(context), child: const Text('Batal')), ElevatedButton(onPressed:(){ if(nameC.text.isEmpty) return; setState(()=>groups.add(Group(name:nameC.text, freq:freq, amount:int.tryParse(amtC.text)??0, members:[]))); _save(); Navigator.pop(context); }, child: const Text('Simpan')) ]));
  }
  @override Widget build(BuildContext context){
    return Scaffold(appBar: AppBar(title: const Text('ArisanKu'), backgroundColor: Colors.teal, foregroundColor: Colors.white, actions:[ Padding(padding: const EdgeInsets.all(8), child: Chip(label: Text(isAdmin ? '👑 ADMIN' : '👀 PENONTON'), backgroundColor: isAdmin ? Colors.amber : Colors.white)) ]), body: Column(children:[
      if(!isAdmin) Container(width: double.infinity, color: Colors.orange.shade100, padding: const EdgeInsets.all(16), child: Column(children:[ const Text('Mau jadi ADMIN?', style: TextStyle(fontWeight: FontWeight.bold, fontSize:18)), const Text('Wajib nonton 1 iklan dulu sampai habis.', textAlign: TextAlign.center), const SizedBox(height:10), ElevatedButton.icon(onPressed:_jadiAdmin, icon: const Icon(Icons.play_circle), label: const Text('🎬 NONTON IKLAN & JADI ADMIN'), style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white)) ])),
      Expanded(child: groups.isEmpty ? const Center(child: Text('Belum ada grup.')) : ListView.builder(itemCount: groups.length, itemBuilder: (_,i){ final g=groups[i]; final paid=g.members.where((m)=>m.paid).length; final terkumpul=paid*g.amount; return Card(margin: const EdgeInsets.all(12), child: ListTile(title: Text(g.name, style: const TextStyle(fontWeight:FontWeight.bold)), subtitle: Text('${g.members.length} Anggota • ${g.freq} • ${rupiah(g.amount)}/orang\nTerkumpul: ${rupiah(terkumpul)} • Sudah Bayar: $paid/${g.members.length}${g.winner!=null ? '\n🏆 Pemenang: ${g.winner}' : ''}'), isThreeLine: true, trailing: const Icon(Icons.chevron_right), onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_)=>DetailPage(group:g, isAdmin:isAdmin, onChanged:(){ _save(); setState((){}); }, onMintaAdmin:_jadiAdmin))); setState((){}); })); })),
    ]), floatingActionButton: FloatingActionButton.extended(onPressed:_addGroup, label: Text(isAdmin ? '+ Buat Grup' : '🔒 Buat Grup (Nonton Iklan)'), icon: const Icon(Icons.add)));
  }
}

class DetailPage extends StatefulWidget { final Group group; final bool isAdmin; final VoidCallback onChanged; final VoidCallback onMintaAdmin; const DetailPage({super.key, required this.group, required this.isAdmin, required this.onChanged, required this.onMintaAdmin}); @override State<DetailPage> createState()=>_DetailPageState(); }
class _DetailPageState extends State<DetailPage> {
  RewardedAd? _undiAd; bool _undiAdReady=false;
  @override void initState(){ super.initState(); _loadUndiAd(); }
  void _loadUndiAd(){
    RewardedAd.load(adUnitId: 'ca-app-pub-3940256099942544/5224354917', request: const AdRequest(), rewardedAdLoadCallback: RewardedAdLoadCallback(onAdLoaded: (ad){ _undiAd=ad; _undiAdReady=true; }, onAdFailedToLoad: (e){ _undiAdReady=false; }));
  }
  String rupiah(int n)=>'Rp ${n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m)=>'${m[1]}.')}';
  void _cekAdmin(VoidCallback aksi){ if(!widget.isAdmin){ showDialog(context: context, builder: (_)=>AlertDialog(title: const Text('🔒 Terkunci'), content: const Text('Fitur ini khusus ADMIN. Nonton 1 iklan dulu yuk.'), actions:[ TextButton(onPressed:()=>Navigator.pop(context), child: const Text('Nanti')), ElevatedButton(onPressed:(){ Navigator.pop(context); widget.onMintaAdmin(); }, child: const Text('Nonton Iklan')) ])); return; } aksi(); }
  void _addMember(){ _cekAdmin((){ final c=TextEditingController(); showDialog(context: context, builder: (_)=>AlertDialog(title: const Text('Anggota Baru'), content: TextField(controller:c, decoration: const InputDecoration(labelText:'Nama')), actions:[ TextButton(onPressed:()=>Navigator.pop(context), child: const Text('Batal')), ElevatedButton(onPressed:(){ if(c.text.isEmpty) return; setState(()=>widget.group.members.add(Member(name:c.text))); widget.onChanged(); Navigator.pop(context); }, child: const Text('Tambah')) ])); }); }
  void _undi(){
    _cekAdmin((){
      if(widget.group.members.isEmpty){ ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Tambah anggota dulu!'))); return; }
      showDialog(context: context, builder: (_)=>AlertDialog(title: const Text('🎬 Nonton Iklan Dulu'), content: const Text('Buat buka hasil undian, wajib nonton 1 iklan sampai selesai ya. Kalau di-skip, undian batal.'), actions:[ TextButton(onPressed:()=>Navigator.pop(context), child: const Text('Batal')), ElevatedButton(onPressed:(){ Navigator.pop(context); _tampilkanIklanUndian(); }, child: const Text('Nonton Iklan')) ]));
    });
  }
  void _tampilkanIklanUndian(){
    if(!_undiAdReady){ ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Iklan lagi loading, tunggu 5 detik...'))); _loadUndiAd(); return; }
    _undiAd!.show(onUserEarnedReward: (ad, reward){ _jalankanUndian(); });
    _undiAd=null; _undiAdReady=false; _loadUndiAd();
  }
  void _jalankanUndian(){
    final candidates=widget.group.members.where((m)=>!m.won).toList();
    if(candidates.isEmpty){ ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Semua sudah pernah menang!'))); return; }
    final winner=candidates[Random().nextInt(candidates.length)];
    setState((){ winner.won=true; widget.group.winner=winner.name; }); widget.onChanged();
    showDialog(context: context, builder: (_)=>AlertDialog(title: const Text('🎉 PEMENANG!'), content: Column(mainAxisSize: MainAxisSize.min, children:[ const Text('Selamat kepada:'), Text(winner.name, style: const TextStyle(fontSize:28, fontWeight:FontWeight.bold, color:Colors.teal)), Text('Dapat ${rupiah(widget.group.amount * widget.group.members.length)}') ]), actions:[ ElevatedButton(onPressed:()=>Navigator.pop(context), child: const Text('Mantap!')) ]));
  }
  @override Widget build(BuildContext context){
    final g=widget.group;
    return Scaffold(appBar: AppBar(title: Text(g.name), backgroundColor: Colors.teal, foregroundColor: Colors.white), body: Column(children:[
      Container(width: double.infinity, color: Colors.teal.shade50, padding: const EdgeInsets.all(16), child: Column(children:[ Text(g.winner!=null ? '🏆 Pemenang: ${g.winner}' : 'Belum ada pemenang'), const SizedBox(height:12), ElevatedButton.icon(onPressed:_undi, icon: const Icon(Icons.casino), label: const Text('🎲 UNDIAN PEMENANG (Nonton Iklan)'), style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white)) ])),
      Expanded(child: ListView.builder(itemCount: g.members.length, itemBuilder: (_,i){ final m=g.members[i]; return ListTile(leading: CircleAvatar(child: Text(m.name[0].toUpperCase())), title: Text('${m.name}${m.won ? ' 🏆' : ''}'), subtitle: Text(m.paid ? 'Sudah Bayar' : 'Belum Bayar'), trailing: Switch(value:m.paid, onChanged:(v){ _cekAdmin((){ setState(()=>m.paid=v); widget.onChanged(); }); })); })),
    ]), floatingActionButton: FloatingActionButton.extended(onPressed:_addMember, label: const Text('Tambah Anggota'), icon: const Icon(Icons.person_add)));
  }
}
