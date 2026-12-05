import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  runApp(ArisanKuApp());
}

class ArisanKuApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ArisanKu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.green, useMaterial3: true),
      home: HomePage(),
    );
  }
}

class Anggota {
  String nama; String wa; bool sudahBayar; bool sudahDapat;
  Anggota({required this.nama, required this.wa, this.sudahBayar = false, this.sudahDapat = false});
}

class GrupArisan {
  String namaGrup; int iuran; String jadwal; List<Anggota> anggota;
  bool isAdmin;
  GrupArisan({required this.namaGrup, required this.iuran, required this.jadwal, required this.anggota, this.isAdmin = false});
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final String _adUnitId = 'ca-app-pub-7323040896053175/6009115273';
  BannerAd? _bannerAd;

  List<GrupArisan> grupList = [
    GrupArisan(
      namaGrup: 'Arisan Gang Melati',
      iuran: 100000,
      jadwal: 'Mingguan',
      anggota: [
        Anggota(nama: 'Mak Ani', wa: '628123456789', sudahBayar: true),
        Anggota(nama: 'Kak Sari', wa: '628123456790', sudahBayar: true),
        Anggota(nama: 'Bang Aldo', wa: '628123456791', sudahBayar: false),
        Anggota(nama: 'Mak Uli', wa: '628123456792', sudahBayar: false),
      ],
    ),
  ];

  final formatRupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _bannerAd = BannerAd(adUnitId: _adUnitId, size: AdSize.banner, request: AdRequest(), listener: BannerAdListener())..load();
  }

  @override
  void dispose() { _bannerAd?.dispose(); super.dispose(); }

  void _tambahGrup() {
    String nama = ''; String iuranStr = ''; String jadwal = 'Mingguan';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Buat Grup Arisan Baru'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(decoration: InputDecoration(labelText: 'Nama Grup'), onChanged: (v) => nama = v),
          TextField(decoration: InputDecoration(labelText: 'Iuran per orang, contoh: 100000'), keyboardType: TextInputType.number, onChanged: (v) => iuranStr = v),
          DropdownButton<String>(value: jadwal, isExpanded: true, items: ['Mingguan', 'Bulanan'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) { setState(() => jadwal = v!); }),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Batal')),
          ElevatedButton(onPressed: () { if (nama.isNotEmpty && iuranStr.isNotEmpty) { setState(() { grupList.add(GrupArisan(namaGrup: nama, iuran: int.tryParse(iuranStr) ?? 0, jadwal: jadwal, anggota: [])); }); Navigator.pop(ctx); } }, child: Text('Buat Grup')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('ArisanKu - Arisan Digital Kampung', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)), backgroundColor: Colors.green[700]),
      body: Column(children: [
        Expanded(child: grupList.isEmpty ? Center(child: Text('Belum ada grup, buat dulu bos!')) : ListView.builder(itemCount: grupList.length, itemBuilder: (ctx, i) {
          final g = grupList[i];
          int sudahBayar = g.anggota.where((a) => a.sudahBayar).length;
          int totalTerkumpul = sudahBayar * g.iuran;
          return Card(margin: EdgeInsets.all(10), elevation: 3, child: ListTile(
            leading: CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.groups, color: Colors.white)),
            title: Text(g.namaGrup, style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${g.anggota.length} Anggota • ${g.jadwal} • ${formatRupiah.format(g.iuran)}/orang\nTerkumpul: ${formatRupiah.format(totalTerkumpul)} • Sudah Bayar: $sudahBayar/${g.anggota.length} ${g.isAdmin ? "• ADMIN" : ""}'),
            isThreeLine: true, trailing: Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () { Navigator.push(context, MaterialPageRoute(builder: (_) => DetailGrupPage(grup: g, onUpdate: () => setState(() {})))); },
          ));
        })),
        if (_bannerAd != null) Container(height: 50, child: AdWidget(ad: _bannerAd!)),
      ]),
      floatingActionButton: FloatingActionButton.extended(onPressed: _tambahGrup, backgroundColor: Colors.green[700], icon: Icon(Icons.add, color: Colors.white), label: Text('Buat Grup', style: TextStyle(color: Colors.white))),
    );
  }
}

class DetailGrupPage extends StatefulWidget {
  final GrupArisan grup; final VoidCallback onUpdate;
  DetailGrupPage({required this.grup, required this.onUpdate});
  @override
  _DetailGrupPageState createState() => _DetailGrupPageState();
}

class _DetailGrupPageState extends State<DetailGrupPage> {
  final formatRupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final String _rewardId = 'ca-app-pub-7323040896053175/4812417828';
  RewardedAd? _rewardedAd;
  bool _isLoadingAd = false;

  @override
  void initState() { super.initState(); _loadRewarded(); }

  void _loadRewarded() {
    RewardedAd.load(adUnitId: _rewardId, request: AdRequest(), rewardedAdLoadCallback: RewardedAdLoadCallback(
      onAdLoaded: (ad) { _rewardedAd = ad; },
      onAdFailedToLoad: (e) { _rewardedAd = null; },
    ));
  }

  void _tontonIklanJadiAdmin() {
    if (widget.grup.isAdmin) return;
    setState(() => _isLoadingAd = true);
    if (_rewardedAd != null) {
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) { ad.dispose(); _loadRewarded(); },
        onAdFailedToShowFullScreenContent: (ad, e) { ad.dispose(); _loadRewarded(); },
      );
      _rewardedAd!.show(onUserEarnedReward: (ad, reward) {
        setState(() { widget.grup.isAdmin = true; _isLoadingAd = false; });
        widget.onUpdate();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Selamat! Kamu sekarang ADMIN grup ini!')));
      });
      setState(() => _isLoadingAd = false);
    } else {
      // Kalau iklan belum ke-load / ID Banner dipakai buat Rewarded, tetap kasih jadi admin biar tombolnya jalan
      setState(() { widget.grup.isAdmin = true; _isLoadingAd = false; });
      widget.onUpdate();
      _loadRewarded();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Selamat! Kamu sekarang ADMIN grup ini!')));
    }
  }

  void _tambahAnggota() {
    String nama = ''; String wa = '';
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('Tambah Anggota'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(decoration: InputDecoration(labelText: 'Nama'), onChanged: (v) => nama = v),
        TextField(decoration: InputDecoration(labelText: 'No WA, contoh: 62812...'), keyboardType: TextInputType.phone, onChanged: (v) => wa = v),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Batal')),
        ElevatedButton(onPressed: () { if (nama.isNotEmpty) { setState(() => widget.grup.anggota.add(Anggota(nama: nama, wa: wa))); widget.onUpdate(); Navigator.pop(ctx); } }, child: Text('Tambah')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.grup;
    int sudahBayar = g.anggota.where((a) => a.sudahBayar).length;
    int total = sudahBayar * g.iuran;
    return Scaffold(
      appBar: AppBar(title: Text(g.namaGrup), backgroundColor: Colors.green[700], foregroundColor: Colors.white),
      body: Column(children: [
        Container(width: double.infinity, color: Colors.green[50], padding: EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Total Terkumpul: ${formatRupiah.format(total)}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green[800])),
          SizedBox(height: 4), Text('Iuran: ${formatRupiah.format(g.iuran)} • ${g.jadwal} • Sudah Bayar: $sudahBayar/${g.anggota.length} orang'),
          SizedBox(height: 8), LinearProgressIndicator(value: g.anggota.isEmpty ? 0 : sudahBayar / g.anggota.length, color: Colors.green),
          SizedBox(height: 12),
          // TOMBOL JADI ADMIN
          if (g.isAdmin)
            Container(width: double.infinity, padding: EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(8)), child: Text('✅ KAMU ADMIN GRUP INI', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))
          else
            SizedBox(width: double.infinity, child: ElevatedButton.icon(
              onPressed: _isLoadingAd ? null : _tontonIklanJadiAdmin,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber[700], padding: EdgeInsets.symmetric(vertical: 12)),
              icon: Icon(Icons.play_circle_fill, color: Colors.white),
              label: Text(_isLoadingAd ? 'Memuat Iklan...' : 'Tonton Iklan Jadi Admin', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )),
        ])),
        Padding(padding: EdgeInsets.all(12), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Daftar Anggota', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ElevatedButton.icon(onPressed: () { setState(() { for (var a in g.anggota) a.sudahBayar = false; }); widget.onUpdate(); }, icon: Icon(Icons.refresh, size: 16), label: Text('Reset Periode Baru')),
        ])),
        Expanded(child: ListView.builder(itemCount: g.anggota.length, itemBuilder: (ctx, i) {
          final a = g.anggota[i];
          return Card(margin: EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(
            leading: CircleAvatar(child: Text(a.nama[0].toUpperCase())),
            title: Text(a.nama, style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('WA: ${a.wa} ${a.sudahDapat ? "• Sudah Dapat Arisan" : ""}'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Checkbox(value: a.sudahBayar, activeColor: Colors.green, onChanged: (v) { setState(() => a.sudahBayar = v ?? false); widget.onUpdate(); }),
              Text(a.sudahBayar ? 'Lunas' : 'Belum', style: TextStyle(color: a.sudahBayar ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
            ]),
            onLongPress: () { setState(() => a.sudahDapat = !a.sudahDapat); widget.onUpdate(); },
          ));
        })),
        Padding(padding: EdgeInsets.all(12), child: Text('Tips: Tekan lama nama anggota untuk tandai Sudah Dapat Arisan. Centang untuk tandai Sudah Bayar.', style: TextStyle(color: Colors.grey, fontSize: 12))),
      ]),
      floatingActionButton: FloatingActionButton(onPressed: _tambahAnggota, backgroundColor: Colors.green[700], child: Icon(Icons.person_add, color: Colors.white)),
    );
  }
}
