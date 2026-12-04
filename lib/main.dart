import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ArisanKu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<String> _slots = List.generate(10, (i) => 'Slot ${i + 1} - Kosong');
  final TextEditingController _namaController = TextEditingController();
  int _jumlahSlot = 10;

  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;

  // ID ASLI LU BOS - UDAH BENER
  final String _adUnitId = 'ca-app-pub-7323040896053175/6009115273';

  @override
  void initState() {
    super.initState();
    _loadRewardedAd();
  }

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          setState(() {
            _rewardedAd = ad;
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (error) {
          _rewardedAd = null;
          _isAdLoaded = false;
        },
      ),
    );
  }

  void _showRewardedAd(VoidCallback onReward) {
    if (_rewardedAd != null) {
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _loadRewardedAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _loadRewardedAd();
        },
      );
      _rewardedAd!.show(
        onUserEarnedReward: (ad, reward) {
          onReward();
        },
      );
      _rewardedAd = null;
      _isAdLoaded = false;
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Iklan belum siap, coba lagi sebentar...')),
      );
      _loadRewardedAd();
    }
  }

  void _tambahSlot() {
    _showRewardedAd(() {
      setState(() {
        _jumlahSlot++;
        _slots.add('Slot $_jumlahSlot - Kosong');
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Berhasil! 1 Slot baru ditambahkan')),
      );
    });
  }

  void _tambahNama(int index) {
    showDialog(
      context: context,
      builder: (context) {
        _namaController.clear();
        return AlertDialog(
          title: Text('Isi Slot ${index + 1}'),
          content: TextField(
            controller: _namaController,
            decoration: const InputDecoration(
              labelText: 'Nama Peserta',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (_namaController.text.isNotEmpty) {
                  setState(() {
                    _slots[index] = _namaController.text;
                  });
                  Navigator.pop(context);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  void _hapusSlot(int index) {
    setState(() {
      _slots.removeAt(index);
      _jumlahSlot--;
    });
  }

  @override
  void dispose() {
    _rewardedAd?.dispose();
    _namaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ArisanKu'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.teal.shade50,
            child: Column(
              children: [
                Text(
                  'Total Slot: $_jumlahSlot',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _tambahSlot,
                  icon: const Icon(Icons.play_circle_fill),
                  label: Text(_isAdLoaded ? 'Tonton Iklan + Tambah Slot' : 'Memuat Iklan...'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _slots.length,
              itemBuilder: (context, index) {
                bool isKosong = _slots[index].contains('Kosong');
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isKosong ? Colors.grey : Colors.teal,
                      child: Text('${index + 1}', style: const TextStyle(color: Colors.white)),
                    ),
                    title: Text(_slots[index]),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _tambahNama(index),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _hapusSlot(index),
                        ),
                      ],
                    ),
                    onTap: () => _tambahNama(index),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
