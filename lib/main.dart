import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'dart:math';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  runApp(ArisanApp());
}

class ArisanApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ArisanKu',
      theme: ThemeData(primarySwatch: Colors.teal),
      home: ArisanHome(),
    );
  }
}

class Member {
  String name;
  bool paid;
  Member({required this.name, this.paid = false});
}

class ArisanHome extends StatefulWidget {
  @override
  _ArisanHomeState createState() => _ArisanHomeState();
}

class _ArisanHomeState extends State<ArisanHome> {
  List<Member> members = List.generate(10, (i) => Member(name: 'Slot Kosong'));
  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;
  String _winner = '';
  bool _isWaitingForDraw = false;

  // ID ASLI LU
  final String _adUnitId = 'ca-app-pub-7323040896053175/6009115273';

  @override
  void initState() {
    super.initState();
    _loadRewardedAd();
  }

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: _adUnitId,
      request: AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          setState(() { _rewardedAd = ad; _isAdLoaded = true; });
        },
        onAdFailedToLoad: (err) {
          setState(() { _isAdLoaded = false; });
          Future.delayed(Duration(seconds: 5), _loadRewardedAd);
        },
      ),
    );
  }

  bool get allPaid {
    // Cek: semua slot udah ada nama DAN udah bayar semua
    if (members.isEmpty) return false;
    return members.every((m) => m.name != 'Slot Kosong' && m.paid);
  }

  void _showAddSlotAd() {
    if (!_isAdLoaded) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Memuat Iklan... Coba lagi sebentar')));
      return;
    }
    _rewardedAd?.show(onUserEarnedReward: (ad, reward) {
      setState(() {
        int idx = members.indexWhere((m) => m.name == 'Slot Kosong');
        if (idx != -1) {
          members[idx].name = 'Anggota ${idx + 1}';
        }
      });
      _loadRewardedAd();
    });
  }

  // === FITUR BARU: UNDIAN PEMENANG WAJIB NONTON IKLAN ===
  void _onUndianClicked() {
    if (!_isAdLoaded) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Memuat Iklan Undian... Tunggu sebentar')));
      _loadRewardedAd();
      return;
    }
    // Tandai lagi nunggu undian, biar abis nonton langsung undian
    setState(() { _isWaitingForDraw = true; });
    _rewardedAd?.show(onUserEarnedReward: (ad, reward) {
      // ABIS NONTON IKLAN, BARU UNDIAN JALAN
      _doUndian();
      _loadRewardedAd();
    });
    // Kalau user skip iklan, batalin
    _rewardedAd?.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        if (_isWaitingForDraw) {
          setState(() { _isWaitingForDraw = false; });
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Tonton sampai habis untuk Undian!')));
        }
        ad.dispose();
      },
    );
  }

  void _doUndian() {
    final random = Random();
    final validMembers = members.where((m) => m.name != 'Slot Kosong').toList();
    final picked = validMembers[random.nextInt(validMembers.length)];
    setState(() {
      _winner = picked.name;
      _isWaitingForDraw = false;
    });
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('🎉 PEMENANG! 🎉'),
        content: Text('Selamat! Pemenang arisan kali ini adalah:\n\n$_winner', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text('OK'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('ArisanKu - Admin'), backgroundColor: Colors.teal),
      body: Column(
        children: [
          if (_winner.isNotEmpty)
            Container(
              width: double.infinity, color: Colors.amber[100],
              padding: EdgeInsets.all(12),
              child: Text('🏆 Pemenang Terakhir: $_winner', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: members.length,
              itemBuilder: (context, i) {
                return ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(members[i].name),
                  trailing: Checkbox(
                    value: members[i].paid,
                    onChanged: (v) => setState(() => members[i].paid = v ?? false),
                  ),
                  onTap: () {
                    // Edit nama
                    TextEditingController c = TextEditingController(text: members[i].name);
                    showDialog(context: context, builder: (_) => AlertDialog(
                      title: Text('Edit Nama'),
                      content: TextField(controller: c),
                      actions: [TextButton(onPressed: () { setState(() => members[i].name = c.text); Navigator.pop(context); }, child: Text('Simpan'))],
                    ));
                  },
                );
              },
            ),
          ),
          // TOMBOL TAMBAH SLOT (IKLAN)
          Padding(
            padding: EdgeInsets.all(10),
            child: ElevatedButton(
              onPressed: _showAddSlotAd,
              child: Text(_isAdLoaded ? 'Tonton Iklan + Tambah Slot' : 'Memuat Iklan...'),
              style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 50)),
            ),
          ),
          // TOMBOL UNDIAN - HANYA MUNCUL KALAU SEMUA UDAH BAYAR
          if (allPaid)
            Padding(
              padding: EdgeInsets.fromLTRB(10, 0, 10, 16),
              child: ElevatedButton(
                onPressed: _onUndianClicked,
                child: Text('🎲 UNDIAN PEMENANG - Tonton Iklan Dulu'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, minimumSize: Size(double.infinity, 55)),
              ),
            ),
        ],
      ),
    );
  }
}
