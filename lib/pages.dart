import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'data.dart';
import 'theme.dart';
import 'widget_settings.dart';

export 'widget_settings.dart' show WidgetSettingsPage;

// ---------- helper umum ----------

Widget futureView<T>(Future<T> f, Widget Function(T data) build) {
  return FutureBuilder<T>(
    future: f,
    builder: (context, snap) {
      if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
      if (snap.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator(color: C.ink));
      }
      return build(snap.data as T);
    },
  );
}

Future<bool> confirm(BuildContext context, String msg) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(msg),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
      ],
    ),
  );
  return r ?? false;
}

void openAdd(BuildContext context, [Tx? tx]) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => AddTxPage(tx: tx)));

class MonthBar extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onChanged;
  const MonthBar({super.key, required this.month, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ComicIcon(Icons.chevron_left_rounded,
              () => onChanged(DateTime(month.year, month.month - 1, 1))),
          SizedBox(
            width: 200,
            child: Text(monthLabel(month), textAlign: TextAlign.center, style: head(26)),
          ),
          ComicIcon(Icons.chevron_right_rounded,
              () => onChanged(DateTime(month.year, month.month + 1, 1))),
        ],
      ),
    );
  }
}

class TxTile extends StatelessWidget {
  final Tx tx;
  final VoidCallback? onTap;
  const TxTile({super.key, required this.tx, this.onTap});

  @override
  Widget build(BuildContext context) {
    final income = tx.type == 'income';
    return ComicCard(
      padding: const EdgeInsets.all(12),
      radius: 16,
      shadow: 3,
      onTap: onTap,
      child: Row(children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: income ? C.mint : C.pink,
            shape: BoxShape.circle,
            border: Border.all(color: C.ink, width: 2),
          ),
          child: Text(tx.categoryIcon, style: const TextStyle(fontSize: 22)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tx.note.isEmpty ? tx.categoryName : tx.note,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            Text('${tx.categoryName} • ${tx.accountName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: C.muted)),
          ]),
        ),
        const SizedBox(width: 8),
        Text('${income ? '+' : '-'}${rp(tx.amount)}',
            style: head(20, color: income ? C.income : C.expense)),
      ]),
    );
  }
}

Widget _emptyCard(String text) => ComicCard(
      child: Center(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600))),
    );

// ---------- Beranda ----------

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  Widget _stat(String label, String emoji, int v, Color color) => Expanded(
        child: ComicCard(
          color: color,
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$emoji $label',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(rp(v), style: head(26)),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    final now = DateTime.now();
    final from = monthStart(now), to = nextMonth(now);
    return ComicScaffold(
      appBar: comicBar('DuitlySpace', actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: ComicIcon(
            Icons.widgets_rounded,
            () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const WidgetSettingsPage())),
            color: C.yellow,
          ),
        ),
      ]),
      fab: FloatingActionButton.extended(
        onPressed: () => openAdd(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Catat!'),
      ),
      body: futureView<List<Object>>(
        Future.wait<Object>([
          Db.totalAssets(),
          Db.sum('income', from, to),
          Db.sum('expense', from, to),
          Db.txs(limit: 5),
        ]),
        (r) {
          final total = r[0] as int;
          final inc = r[1] as int;
          final exp = r[2] as int;
          final recent = r[3] as List<Tx>;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 28, 20, 110),
            children: [
              Stack(clipBehavior: Clip.none, children: [
                ComicCard(
                  color: C.sky,
                  shadow: 5,
                  padding: const EdgeInsets.fromLTRB(18, 30, 18, 18),
                  child: Row(children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(rp(total), style: head(42)),
                      ),
                    ),
                    const Text('💰', style: TextStyle(fontSize: 38)),
                  ]),
                ),
                const Positioned(top: -14, left: 14, child: Sticker('TOTAL ASET', C.yellow, angle: -0.05)),
              ]),
              const SizedBox(height: 20),
              Row(children: [
                _stat('MASUK BULAN INI', '⬇️', inc, C.mint),
                const SizedBox(width: 14),
                _stat('KELUAR BULAN INI', '⬆️', exp, C.pink),
              ]),
              const SizedBox(height: 18),
              ComicCard(
                color: C.yellow,
                padding: const EdgeInsets.all(14),
                onTap: () => openAdd(context),
                child: const Row(children: [
                  Text('💸', style: TextStyle(fontSize: 26)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Udah catat pengeluaran hari ini? Tap di sini!',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  Icon(Icons.arrow_forward_rounded),
                ]),
              ),
              const SizedBox(height: 22),
              Text('Transaksi terakhir', style: head(26)),
              const SizedBox(height: 10),
              if (recent.isEmpty)
                _emptyCard('Belum ada transaksi 🫥')
              else
                for (final t in recent) ...[
                  TxTile(tx: t, onTap: () => openAdd(context, t)),
                  const SizedBox(height: 14),
                ],
            ],
          );
        },
      ),
    );
  }
}

// ---------- Riwayat ----------

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  DateTime month = monthStart(DateTime.now());
  String filter = 'all';

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    return ComicScaffold(
      appBar: comicBar('Riwayat'),
      body: Column(children: [
        MonthBar(month: month, onChanged: (m) => setState(() => month = m)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'all', label: Text('Semua')),
              ButtonSegment(value: 'income', label: Text('Masuk')),
              ButtonSegment(value: 'expense', label: Text('Keluar')),
            ],
            selected: {filter},
            onSelectionChanged: (s) => setState(() => filter = s.first),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: futureView<List<Tx>>(
            Db.txs(from: monthStart(month), to: nextMonth(month)),
            (all) {
              final list = filter == 'all' ? all : all.where((t) => t.type == filter).toList();
              if (list.isEmpty) {
                return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 20, 0),
                    child: Align(
                        alignment: Alignment.topCenter,
                        child: _emptyCard('Tidak ada transaksi 🫥')));
              }
              final items = <Object>[];
              DateTime? last;
              for (final t in list) {
                final d = DateTime(t.date.year, t.date.month, t.date.day);
                if (last != d) {
                  items.add(d);
                  last = d;
                }
                items.add(t);
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 20, 110),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final it = items[i];
                  if (it is DateTime) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 10),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Sticker(DateFormat('EEE, d MMM', 'id_ID').format(it), Colors.white,
                            angle: -0.02),
                      ),
                    );
                  }
                  final t = it as Tx;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Dismissible(
                      key: ValueKey('tx-${t.id}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        decoration: BoxDecoration(
                          color: C.expense,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete_rounded, color: Colors.white),
                      ),
                      confirmDismiss: (_) => confirm(context, 'Hapus transaksi ini?'),
                      onDismissed: (_) async {
                        await Db.deleteTx(t.id!);
                        if (context.mounted) context.read<AppState>().changed();
                      },
                      child: TxTile(tx: t, onTap: () => openAdd(context, t)),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

// ---------- Statistik ----------

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});
  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  DateTime month = monthStart(DateTime.now());

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    final from = monthStart(month), to = nextMonth(month);
    final prevFrom = DateTime(month.year, month.month - 1, 1);
    return ComicScaffold(
      appBar: comicBar('Statistik', actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: ComicIcon(
            Icons.description_rounded,
            () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => ReportPage(initial: month))),
            color: C.yellow,
          ),
        ),
      ]),
      body: Column(children: [
        MonthBar(month: month, onChanged: (m) => setState(() => month = m)),
        Expanded(
          child: futureView<List<Object>>(
            Future.wait<Object>([Db.expenseByCategory(from, to), Db.sum('expense', prevFrom, from)]),
            (r) {
              final cats = r[0] as List<CatTotal>;
              final prev = r[1] as int;
              final total = cats.fold<int>(0, (s, c) => s + c.total);
              String cmp;
              if (prev == 0) {
                cmp = 'Belum ada data bulan sebelumnya';
              } else {
                final diff = total - prev;
                cmp =
                    '${diff >= 0 ? '📈 Naik' : '📉 Turun'} ${(diff.abs() * 100 / prev).toStringAsFixed(0)}% dibanding bulan lalu';
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 20, 110),
                children: [
                  Stack(clipBehavior: Clip.none, children: [
                    ComicCard(
                      color: C.sky,
                      padding: const EdgeInsets.fromLTRB(18, 28, 18, 16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(rp(total), style: head(38)),
                        const SizedBox(height: 2),
                        Text(cmp, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ]),
                    ),
                    const Positioned(top: -14, left: 14, child: Sticker('PENGELUARAN', C.pink, angle: -0.05)),
                  ]),
                  const SizedBox(height: 20),
                  if (cats.isEmpty)
                    _emptyCard('Belum ada pengeluaran bulan ini 🫥')
                  else ...[
                    ComicCard(
                      child: SizedBox(
                        height: 230,
                        child: PieChart(PieChartData(
                          sectionsSpace: 0,
                          centerSpaceRadius: 44,
                          sections: [
                            for (var i = 0; i < cats.length; i++)
                              PieChartSectionData(
                                value: cats[i].total.toDouble(),
                                color: kPalette[i % kPalette.length],
                                title: '',
                                radius: 62,
                                borderSide: const BorderSide(color: C.ink, width: 2.5),
                              ),
                          ],
                        )),
                      ),
                    ),
                    const SizedBox(height: 18),
                    for (var i = 0; i < cats.length; i++) ...[
                      ComicCard(
                        padding: const EdgeInsets.all(12),
                        radius: 16,
                        shadow: 3,
                        child: Row(children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: kPalette[i % kPalette.length],
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: C.ink, width: 2),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text('${cats[i].icon} ${cats[i].name}',
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(rp(cats[i].total), style: head(18)),
                            Text('${(cats[i].total * 100 / total).toStringAsFixed(1)}%',
                                style: const TextStyle(fontSize: 12, color: C.muted)),
                          ]),
                        ]),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ],
                ],
              );
            },
          ),
        ),
      ]),
    );
  }
}

// ---------- Report bulanan ----------

class ReportPage extends StatefulWidget {
  final DateTime initial;
  const ReportPage({super.key, required this.initial});
  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  late DateTime month = monthStart(widget.initial);

  Widget _row(String l, String v, Color? c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(l, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(v, style: head(22, color: c ?? C.ink)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final from = monthStart(month), to = nextMonth(month);
    return ComicScaffold(
      appBar: comicBar('Report Bulanan'),
      body: Column(children: [
        MonthBar(month: month, onChanged: (m) => setState(() => month = m)),
        Expanded(
          child: futureView<List<Object>>(
            Future.wait<Object>([
              Db.sum('income', from, to),
              Db.sum('expense', from, to),
              Db.expenseByCategory(from, to),
              Db.txs(from: from, to: to),
            ]),
            (r) {
              final inc = r[0] as int, exp = r[1] as int;
              final cats = r[2] as List<CatTotal>;
              final count = (r[3] as List<Tx>).length;
              final net = inc - exp;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 20, 40),
                children: [
                  Stack(clipBehavior: Clip.none, children: [
                    ComicCard(
                      color: Colors.white,
                      padding: const EdgeInsets.fromLTRB(18, 26, 18, 14),
                      child: Column(children: [
                        _row('Total pemasukan', rp(inc), C.income),
                        _row('Total pengeluaran', rp(exp), C.expense),
                        const Divider(),
                        _row('Selisih', rp(net), net >= 0 ? C.income : C.expense),
                        _row('Jumlah transaksi', '$count', null),
                      ]),
                    ),
                    const Positioned(top: -14, left: 14, child: Sticker('RINGKASAN', C.yellow, angle: -0.05)),
                  ]),
                  const SizedBox(height: 22),
                  Text('Pengeluaran per kategori', style: head(26)),
                  const SizedBox(height: 10),
                  if (cats.isEmpty)
                    _emptyCard('Belum ada pengeluaran 🫥')
                  else
                    for (final c in cats) ...[
                      ComicCard(
                        padding: const EdgeInsets.all(12),
                        radius: 16,
                        shadow: 3,
                        child: Row(children: [
                          Expanded(
                            child: Text('${c.icon} ${c.name}',
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Text('${rp(c.total)}  (${(c.total * 100 / exp).toStringAsFixed(1)}%)',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ]),
                      ),
                      const SizedBox(height: 14),
                    ],
                ],
              );
            },
          ),
        ),
      ]),
    );
  }
}

// ---------- Aset ----------

class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    return ComicScaffold(
      appBar: comicBar('Aset'),
      fab: FloatingActionButton(
        onPressed: () => showDialog(context: context, builder: (_) => const _AccountDialog()),
        child: const Icon(Icons.add_rounded),
      ),
      body: futureView<List<Account>>(Db.accounts(), (list) {
        final total = list.fold<int>(0, (s, a) => s + a.balance);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 28, 20, 110),
          children: [
            Stack(clipBehavior: Clip.none, children: [
              ComicCard(
                color: C.yellow,
                shadow: 5,
                padding: const EdgeInsets.fromLTRB(18, 30, 18, 18),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(rp(total), style: head(40)),
                ),
              ),
              const Positioned(top: -14, left: 14, child: Sticker('TOTAL ASET', C.sky, angle: -0.05)),
            ]),
            const SizedBox(height: 20),
            for (final a in list) ...[
              ComicCard(
                color: a.type == 'cash' ? C.mint : C.sky,
                padding: const EdgeInsets.all(14),
                onTap: () => showDialog(
                    context: context, builder: (_) => _AccountDialog(account: a)),
                child: Row(children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: C.ink, width: 2),
                    ),
                    child: Icon(a.type == 'cash'
                        ? Icons.payments_rounded
                        : Icons.account_balance_wallet_rounded),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(a.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      Text(a.typeLabel, style: const TextStyle(fontSize: 12, color: C.muted)),
                    ]),
                  ),
                  Text(rp(a.balance), style: head(22)),
                ]),
              ),
              const SizedBox(height: 14),
            ],
          ],
        );
      }),
    );
  }
}

class _AccountDialog extends StatefulWidget {
  final Account? account;
  const _AccountDialog({this.account});
  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  late final nameC = TextEditingController(text: widget.account?.name ?? '');
  late final initC = TextEditingController(text: '${widget.account?.initial ?? 0}');
  late String type = widget.account?.type ?? 'ewallet';

  @override
  void dispose() {
    nameC.dispose();
    initC.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = nameC.text.trim();
    if (name.isEmpty) return;
    final a = Account(
      id: widget.account?.id,
      name: name,
      type: type,
      initial: int.tryParse(initC.text) ?? 0,
    );
    widget.account == null ? await Db.insertAccount(a) : await Db.updateAccount(a);
    if (!mounted) return;
    context.read<AppState>().changed();
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirm(context,
        'Hapus aset ini beserta semua transaksinya? Tindakan ini tidak bisa dibatalkan.');
    if (!ok || !mounted) return;
    await Db.deleteAccount(widget.account!.id!);
    if (!mounted) return;
    context.read<AppState>().changed();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: C.bg,
      title: Text(widget.account == null ? 'Tambah Aset' : 'Edit Aset', style: head(28)),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: nameC,
              decoration: const InputDecoration(labelText: 'Nama (mis. GoPay, Dompet)')),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'cash', label: Text('Cash')),
              ButtonSegment(value: 'ewallet', label: Text('Digital')),
            ],
            selected: {type},
            onSelectionChanged: (s) => setState(() => type = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: initC,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Saldo awal', prefixText: 'Rp '),
          ),
        ]),
      ),
      actions: [
        if (widget.account != null)
          TextButton(
              onPressed: _delete,
              child: const Text('Hapus', style: TextStyle(color: C.expense))),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}

// ---------- Tambah / edit transaksi ----------

class AddTxPage extends StatefulWidget {
  final Tx? tx;
  const AddTxPage({super.key, this.tx});
  @override
  State<AddTxPage> createState() => _AddTxPageState();
}

class _AddTxPageState extends State<AddTxPage> {
  String type = 'expense';
  int? accountId;
  int? categoryId;
  DateTime date = DateTime.now();
  final amountC = TextEditingController();
  final noteC = TextEditingController();
  List<Account> accounts = [];
  List<Category> cats = [];

  @override
  void initState() {
    super.initState();
    final t = widget.tx;
    if (t != null) {
      type = t.type;
      accountId = t.accountId;
      categoryId = t.categoryId;
      date = t.date;
      amountC.text = '${t.amount}';
      noteC.text = t.note;
    }
    _load();
  }

  Future<void> _load() async {
    final a = await Db.accounts();
    final c = await Db.categories();
    if (!mounted) return;
    setState(() {
      accounts = a;
      cats = c;
      accountId ??= a.isEmpty ? null : a.first.id;
    });
  }

  @override
  void dispose() {
    amountC.dispose();
    noteC.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
        context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (d != null) {
      setState(() => date = DateTime(d.year, d.month, d.day, date.hour, date.minute));
    }
  }

  Future<void> _save() async {
    final amount = int.tryParse(amountC.text) ?? 0;
    if (amount <= 0 || accountId == null || categoryId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Lengkapi nominal, aset, dan kategori')));
      return;
    }
    final t = Tx(
      id: widget.tx?.id,
      accountId: accountId!,
      categoryId: categoryId!,
      type: type,
      amount: amount,
      note: noteC.text.trim(),
      date: date,
    );
    widget.tx == null ? await Db.insertTx(t) : await Db.updateTx(t);
    if (!mounted) return;
    context.read<AppState>().changed();
    Navigator.pop(context);
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t, style: head(22)),
      );

  @override
  Widget build(BuildContext context) {
    final filtered = cats.where((c) => c.type == type).toList();
    final amount = int.tryParse(amountC.text) ?? 0;
    return ComicScaffold(
      appBar: comicBar(widget.tx == null ? 'Catat Transaksi' : 'Edit Transaksi'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 20, 40), children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'expense', label: Text('Pengeluaran')),
            ButtonSegment(value: 'income', label: Text('Pemasukan')),
          ],
          selected: {type},
          onSelectionChanged: (s) => setState(() {
            type = s.first;
            categoryId = null;
          }),
        ),
        const SizedBox(height: 20),
        _label('Nominal'),
        TextField(
          controller: amountC,
          autofocus: widget.tx == null,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: head(34),
          decoration: InputDecoration(
            prefixText: 'Rp ',
            prefixStyle: head(34),
            helperText: amount > 0 ? rp(amount) : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 18),
        _label('Aset'),
        DropdownButtonFormField<int>(
          value: accountId,
          items: [for (final a in accounts) DropdownMenuItem(value: a.id, child: Text(a.name))],
          onChanged: (v) => setState(() => accountId = v),
        ),
        const SizedBox(height: 18),
        _label('Kategori'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in filtered)
            ChoiceChip(
              label: Text('${c.icon} ${c.name}'),
              selected: categoryId == c.id,
              onSelected: (_) => setState(() => categoryId = c.id),
            ),
        ]),
        const SizedBox(height: 18),
        _label('Tanggal'),
        ComicCard(
          padding: const EdgeInsets.all(14),
          radius: 14,
          shadow: 3,
          onTap: _pickDate,
          child: Row(children: [
            const Icon(Icons.calendar_month_rounded),
            const SizedBox(width: 12),
            Text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ),
        const SizedBox(height: 18),
        _label('Catatan'),
        TextField(controller: noteC, decoration: const InputDecoration(hintText: 'Opsional')),
        const SizedBox(height: 28),
        FilledButton(onPressed: _save, child: const Text('SIMPAN!')),
      ]),
    );
  }
}
