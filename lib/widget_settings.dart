import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'app_state.dart';
import 'data.dart';
import 'theme.dart';

class WidgetSettingsPage extends StatefulWidget {
  const WidgetSettingsPage({super.key});
  @override
  State<WidgetSettingsPage> createState() => _WidgetSettingsPageState();
}

class _WidgetSettingsPageState extends State<WidgetSettingsPage> {
  WidgetCfg? cfg;
  List<Account> accounts = [];
  List<Category> cats = [];
  final titleC = TextEditingController();
  final limitC = TextEditingController();
  final safeC = TextEditingController();
  final overC = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    titleC.dispose();
    limitC.dispose();
    safeC.dispose();
    overC.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final c = await WidgetCfg.load();
    final a = await Db.accounts();
    final k = (await Db.categories()).where((e) => e.type == 'expense').toList();
    titleC.text = c.title;
    limitC.text = c.limit;
    safeC.text = c.lblSafe;
    overC.text = c.lblOver;
    if (!mounted) return;
    setState(() {
      cfg = c;
      accounts = a;
      cats = k;
    });
  }

  Future<void> _pick(bool safe) async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
    if (x == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final dest =
        '${dir.path}/widget_${safe ? 'safe' : 'over'}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(x.path).copy(dest);
    setState(() => safe ? cfg!.imgSafe = dest : cfg!.imgOver = dest);
  }

  Future<void> _save() async {
    final c = cfg!;
    c.title = titleC.text.trim();
    c.limit = limitC.text.trim().isEmpty ? '0' : limitC.text.trim();
    c.lblSafe = safeC.text.trim();
    c.lblOver = overC.text.trim();
    await c.save();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Widget diperbarui ✨')));
  }

  Widget _section(String label, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: ComicCard(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: head(22)),
            const SizedBox(height: 10),
            child,
          ]),
        ),
      );

  Widget _imgBox(String path, VoidCallback onTap, VoidCallback onClear) {
    final has = path.isNotEmpty && File(path).existsSync();
    return Stack(children: [
      GestureDetector(
        onTap: onTap,
        child: Container(
          height: 130,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: C.bg,
            border: Border.all(color: C.ink, width: kBorder),
            image: has ? DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover) : null,
          ),
          child: has ? null : const Center(child: Icon(Icons.add_photo_alternate_rounded, size: 36)),
        ),
      ),
      if (has)
        Positioned(
          top: 6,
          right: 6,
          child: GestureDetector(
            onTap: onClear,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: C.ink, width: 2),
              ),
              child: const Icon(Icons.close_rounded, size: 18),
            ),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final c = cfg;
    if (c == null) {
      return ComicScaffold(
        appBar: comicBar('Pengaturan Widget'),
        body: const Center(child: CircularProgressIndicator(color: C.ink)),
      );
    }
    return ComicScaffold(
      appBar: comicBar('Pengaturan Widget'),
      bottom: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _save, child: const Text('SIMPAN!')),
          ),
        ),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 20, 24), children: [
        _section(
          'Judul',
          TextField(
            controller: titleC,
            maxLength: 14,
            decoration: const InputDecoration(hintText: 'Kosong = nama hari'),
          ),
        ),
        _section(
          'Periode',
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'day', label: Text('Hari ini')),
              ButtonSegment(value: 'week', label: Text('Minggu ini')),
              ButtonSegment(value: 'month', label: Text('Bulan ini')),
            ],
            selected: {c.period},
            onSelectionChanged: (s) => setState(() => c.period = s.first),
          ),
        ),
        _section(
          'Kategori',
          Wrap(spacing: 8, runSpacing: 8, children: [
            ChoiceChip(
                label: const Text('Semua'),
                selected: c.cat.isEmpty,
                onSelected: (_) => setState(() => c.cat = '')),
            for (final k in cats)
              ChoiceChip(
                  label: Text('${k.icon} ${k.name}'),
                  selected: c.cat == '${k.id}',
                  onSelected: (_) => setState(() => c.cat = '${k.id}')),
          ]),
        ),
        _section(
          'Wallet',
          Wrap(spacing: 8, runSpacing: 8, children: [
            ChoiceChip(
                label: const Text('Semua'),
                selected: c.wallet.isEmpty,
                onSelected: (_) => setState(() => c.wallet = '')),
            for (final a in accounts)
              ChoiceChip(
                  label: Text(a.name),
                  selected: c.wallet == '${a.id}',
                  onSelected: (_) => setState(() => c.wallet = '${a.id}')),
          ]),
        ),
        _section(
          'Bentuk',
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'square', label: Text('Square')),
              ButtonSegment(value: 'circle', label: Text('Circle')),
              ButtonSegment(value: 'cloud', label: Text('Cloud')),
            ],
            selected: {c.shape},
            onSelectionChanged: (s) => setState(() => c.shape = s.first),
          ),
        ),
        _section(
          'Mode Sadar Diri',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Aktifkan', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Gambar & label berubah kalau pengeluaran melewati batas'),
              value: c.aware,
              onChanged: (v) => setState(() => c.aware = v),
            ),
            if (c.aware) ...[
              const SizedBox(height: 8),
              const Text('Batas wajar (sesuai periode widget)',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              TextField(
                controller: limitC,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(prefixText: 'Rp '),
              ),
              const SizedBox(height: 14),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('✅ PAS AMAN', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _imgBox(c.imgSafe, () => _pick(true), () => setState(() => c.imgSafe = '')),
                    const SizedBox(height: 8),
                    TextField(
                        controller: safeC,
                        maxLength: 14,
                        decoration: const InputDecoration(hintText: 'cth: Aman 😎')),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('🚨 PAS BOROS', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _imgBox(c.imgOver, () => _pick(false), () => setState(() => c.imgOver = '')),
                    const SizedBox(height: 8),
                    TextField(
                        controller: overC,
                        maxLength: 14,
                        decoration: const InputDecoration(hintText: 'cth: Boros 🚨')),
                  ]),
                ),
              ]),
            ] else ...[
              const SizedBox(height: 8),
              const Text('Gambar latar (opsional)', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              _imgBox(c.imgSafe, () => _pick(true), () => setState(() => c.imgSafe = '')),
            ],
          ]),
        ),
      ]),
    );
  }
}
