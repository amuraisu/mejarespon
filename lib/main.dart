
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const WaGratisApp());

class WaGratisApp extends StatelessWidget {
  const WaGratisApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Meja Respon',
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: const Color(0xFF0B141A),
          colorScheme: const ColorScheme.dark(primary: Color(0xFF25D366)),
        ),
        home: const HomePage(),
      );
}

class Rule {
  String keyword, reply, gambar; bool active;
  Rule(this.keyword, this.reply, this.active, [this.gambar = '']);
  Map<String, dynamic> toJson() => {'k': keyword, 'r': reply, 'a': active, 'g': gambar};
  factory Rule.fromJson(Map<String, dynamic> j) => Rule(j['k'], j['r'], j['a'] ?? true, j['g'] ?? '');
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const channel = MethodChannel('wa_gratis/native');
  int tab = 0;
  bool responderOn = true;
  List<Rule> rules = [
    Rule('harga', 'Halo {nama}, ini pricelist kami:\nCireng Rujak Rp5.000\nEs Teh 22oz Rp5.000\nKetik ORDER untuk pesan.', true),
    Rule('lokasi', 'Lokasi kami di Pondok Benowo Indah, Surabaya kak.', true),
    Rule('jam buka', 'Kami buka setiap hari jam 09.00 - 21.00 WIB kak.', true),
    Rule('order', 'Siap kak, format order:\nNama:\nMenu:\nJumlah:\nJam ambil:', true),
  ];
  String fallback = 'Halo kak, terima kasih sudah chat. Ketik HARGA / LOKASI / ORDER ya.';
  final kontakCtrl = TextEditingController();
  final pesanCtrl = TextEditingController(text: 'Halo {nama}, ada promo hari ini di toko kami!');
  int delayDetik = 8;
  List<Map<String, String>> antrean = [];
  bool sending = false;
  List<String> logs = [];
  bool jamAktif = true; int jamBuka = 540, jamTutup = 1260; // menit: 09.00 - 21.00
  String pesanTutup = 'Halo {nama}, terima kasih sudah chat. Saat ini kami tutup, buka lagi jam {jam_buka}. Pesan kakak kami balas saat buka ya.';
  bool sapaAktif = true;
  String pesanSapa = 'Halo {nama} 👋 Selamat datang! Ketik HARGA untuk pricelist, LOKASI untuk alamat, atau ORDER untuk pesan ya.';

  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('rules');
    if (raw != null) setState(() => rules = (jsonDecode(raw) as List).map((e) => Rule.fromJson(e)).toList());
    setState(() { responderOn = p.getBool('on') ?? true; fallback = p.getString('fallback') ?? fallback;
      jamAktif = p.getBool('jamAktif') ?? true; jamBuka = p.getInt('jamBuka') ?? 540; jamTutup = p.getInt('jamTutup') ?? 1260;
      pesanTutup = p.getString('pesanTutup') ?? pesanTutup;
      sapaAktif = p.getBool('sapaAktif') ?? true; pesanSapa = p.getString('pesanSapa') ?? pesanSapa; });
    syncNative();
  }
  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('rules', jsonEncode(rules.map((e) => e.toJson()).toList()));
    await p.setBool('on', responderOn);
    await p.setString('fallback', fallback);
    await p.setBool('jamAktif', jamAktif); await p.setInt('jamBuka', jamBuka); await p.setInt('jamTutup', jamTutup);
    await p.setString('pesanTutup', pesanTutup);
    await p.setBool('sapaAktif', sapaAktif); await p.setString('pesanSapa', pesanSapa);
    syncNative();
  }
  // Kirim aturan ke sisi Android (NotificationListenerService)
  Future<void> syncNative() async {
    try {
      await channel.invokeMethod('setRules', {
        'on': responderOn,
        'fallback': fallback,
        'rules': rules.where((r) => r.active).map((r) => {'k': r.keyword.toLowerCase(), 'r': r.reply, 'g': r.gambar}).toList(),
        'jamAktif': jamAktif, 'jamBuka': jamBuka, 'jamTutup': jamTutup, 'pesanTutup': pesanTutup,
        'sapaAktif': sapaAktif, 'pesanSapa': pesanSapa,
      });
    } catch (_) {}
  }

  String normalize(String n) {
    var x = n.replaceAll(RegExp(r'[^0-9]'), '');
    if (x.startsWith('0')) x = '62${x.substring(1)}';
    return x;
  }

  Future<void> mulaiKirim() async {
    setState(() {
      antrean = kontakCtrl.text.trim().split('\n').where((e) => e.trim().isNotEmpty).map((line) {
        final parts = line.split(',');
        return {'nama': parts.first.trim(), 'nomor': normalize(parts.length > 1 ? parts[1] : parts[0]), 'status': 'pending'};
      }).toList();
      sending = true;
    });
    for (final item in antrean) {
      if (!sending) break;
      final msg = pesanCtrl.text.replaceAll('{nama}', item['nama']!);
      final uri = Uri.parse('https://wa.me/${item['nomor']}?text=${Uri.encodeComponent(msg)}');
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      setState(() { item['status'] = 'dibuka - tekan kirim di WA'; logs.insert(0, '${DateTime.now()} -> ${item['nama']} (${item['nomor']})'); });
      await Future.delayed(Duration(seconds: delayDetik)); // jeda anti-spam, user tekan kirim manual
    }
    setState(() => sending = false);
  }

  @override Widget build(BuildContext context) {
    final pages = [responderPage(), autoSendPage(), logPage()];
    return Scaffold(
      appBar: AppBar(title: const Text('Meja Respon'), backgroundColor: const Color(0xFF1F2C34)),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.smart_toy), label: 'Auto Reply'),
          NavigationDestination(icon: Icon(Icons.send), label: 'Auto Send'),
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'Log'),
        ],
      ),
    );
  }

  Widget responderPage() => ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: SwitchListTile(
          title: const Text('Auto Responder', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          subtitle: const Text('Balas otomatis dari notifikasi WhatsApp. Gratis, tanpa API.'),
          value: responderOn, onChanged: (v) { setState(() => responderOn = v); save(); },
        )),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          icon: const Icon(Icons.notifications_active),
          label: const Text('Aktifkan Izin Baca Notifikasi (wajib 1x)'),
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366), foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
          onPressed: () async {
            try { await channel.invokeMethod('openNotifSettings'); }
            catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal membuka pengaturan: $e'))); }
          },
        ),

        Card(child: Column(children: [
          SwitchListTile(title: const Text('Jam Operasional', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Di luar jam ${fmtJam(jamBuka)} - ${fmtJam(jamTutup)} dibalas pesan tutup'),
            value: jamAktif, onChanged: (v) { setState(() => jamAktif = v); save(); }),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            OutlinedButton(onPressed: () => pilihJam(true), child: Text('Buka ${fmtJam(jamBuka)}')),
            OutlinedButton(onPressed: () => pilihJam(false), child: Text('Tutup ${fmtJam(jamTutup)}')),
          ]),
          Padding(padding: const EdgeInsets.all(12), child: TextFormField(
            initialValue: pesanTutup, maxLines: 3, onChanged: (v) { pesanTutup = v; save(); },
            decoration: const InputDecoration(labelText: 'Pesan saat tutup, pakai {nama} {jam_buka}', border: OutlineInputBorder()))),
        ])),
        Card(child: Column(children: [
          SwitchListTile(title: const Text('Sapa Kontak Baru', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Chat pertama dari nama/nomor baru dibalas sapaan hallo'),
            value: sapaAktif, onChanged: (v) { setState(() => sapaAktif = v); save(); }),
          Padding(padding: const EdgeInsets.all(12), child: TextFormField(
            initialValue: pesanSapa, maxLines: 3, onChanged: (v) { pesanSapa = v; save(); },
            decoration: const InputDecoration(labelText: 'Pesan sapaan, pakai {nama}', border: OutlineInputBorder()))),
        ])),
        const Padding(padding: EdgeInsets.only(top: 8),
          child: Text('Variabel di semua balasan: {nama} = nama pengirim, {jam}, {tanggal}',
            style: TextStyle(color: Colors.amber))),
        const Padding(padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Aturan Keyword', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
        ...rules.asMap().entries.map((e) => Card(child: ListTile(
              title: Text(e.value.keyword, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(e.value.gambar.isEmpty ? e.value.reply : '${e.value.reply}\n🖼 ${e.value.gambar}', maxLines: 3, overflow: TextOverflow.ellipsis),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Switch(value: e.value.active, onChanged: (v) { setState(() => e.value.active = v); save(); }),
                IconButton(icon: const Icon(Icons.delete), onPressed: () { setState(() => rules.removeAt(e.key)); save(); }),
              ]),
              onTap: () => editRule(e.key),
            ))),
        ElevatedButton.icon(icon: const Icon(Icons.add), label: const Text('Tambah Aturan'), onPressed: () => editRule(null)),
        const SizedBox(height: 16),
        const Text('Balasan jika keyword tidak cocok', style: TextStyle(fontWeight: FontWeight.bold)),
        TextFormField(initialValue: fallback, maxLines: 3,
            onChanged: (v) { fallback = v; save(); },
            decoration: const InputDecoration(border: OutlineInputBorder())),
      ]);

  String fmtJam(int menit) => '${(menit ~/ 60).toString().padLeft(2, '0')}.${(menit % 60).toString().padLeft(2, '0')}';
  Future<void> pilihJam(bool buka) async {
    final awal = buka ? jamBuka : jamTutup;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: awal ~/ 60, minute: awal % 60));
    if (t != null) { setState(() { if (buka) { jamBuka = t.hour * 60 + t.minute; } else { jamTutup = t.hour * 60 + t.minute; } }); save(); }
  }
  void editRule(int? index) {
    final k = TextEditingController(text: index == null ? '' : rules[index].keyword);
    final r = TextEditingController(text: index == null ? '' : rules[index].reply);
    final g = TextEditingController(text: index == null ? '' : rules[index].gambar);
    showDialog(context: context, builder: (_) => AlertDialog(
          title: Text(index == null ? 'Tambah Aturan' : 'Edit Aturan'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: k, decoration: const InputDecoration(labelText: 'Keyword, contoh: harga')),
            TextField(controller: r, maxLines: 4, decoration: const InputDecoration(labelText: 'Balasan, pakai {nama}')),
            TextField(controller: g, decoration: const InputDecoration(labelText: 'Link gambar (opsional), contoh link foto menu')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(onPressed: () {
              setState(() {
                if (index == null) { rules.add(Rule(k.text.trim(), r.text.trim(), true, g.text.trim())); }
                else { rules[index].keyword = k.text.trim(); rules[index].reply = r.text.trim(); rules[index].gambar = g.text.trim(); }
              });
              save(); Navigator.pop(context);
            }, child: const Text('Simpan')),
          ],
        ));
  }

  Widget autoSendPage() => ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Kontak (1 baris 1 orang: Nama,Nomor)', style: TextStyle(fontWeight: FontWeight.bold)),
        TextField(controller: kontakCtrl, maxLines: 6,
            decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Budi,081234567890\nSari,085755504002')),
        const SizedBox(height: 12),
        const Text('Pesan, pakai {nama} untuk nama kontak', style: TextStyle(fontWeight: FontWeight.bold)),
        TextField(controller: pesanCtrl, maxLines: 4, decoration: const InputDecoration(border: OutlineInputBorder())),
        Row(children: [
          const Text('Jeda antar kontak: '),
          DropdownButton<int>(value: delayDetik, items: [5, 8, 15, 30].map((e) => DropdownMenuItem(value: e, child: Text('$e detik'))).toList(),
              onChanged: (v) => setState(() => delayDetik = v!)),
        ]),
        const Text('Mode gratis: aplikasi membuka chat satu per satu, kamu tekan tombol kirim di WhatsApp. Ini yang aman dari banned.',
            style: TextStyle(color: Colors.amber)),
        const SizedBox(height: 12),
        ElevatedButton.icon(icon: const Icon(Icons.play_arrow),
            label: Text(sending ? 'Berhenti' : 'Mulai Auto Send'),
            onPressed: () => sending ? setState(() => sending = false) : mulaiKirim()),
        ...antrean.map((a) => ListTile(title: Text('${a['nama']} - ${a['nomor']}'), subtitle: Text(a['status']!))),
      ]);

  Widget logPage() => logs.isEmpty
      ? const Center(child: Text('Belum ada log pengiriman'))
      : ListView(children: logs.map((e) => ListTile(title: Text(e))).toList());
}
