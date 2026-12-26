import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

class WidgetSync {
  static const provider = 'com.example.keuanganku.ExpenseWidgetProvider';

  static Future<void> refresh() async {
    try {
      await HomeWidget.updateWidget(qualifiedAndroidName: provider);
    } catch (_) {}
  }
}

/// Dipanggil setiap data berubah: rebuild halaman + update widget.
class AppState extends ChangeNotifier {
  void changed() {
    notifyListeners();
    WidgetSync.refresh();
  }
}

/// Pengaturan widget. Semua disimpan sebagai String agar mudah dibaca Kotlin.
class WidgetCfg {
  String title = '';
  String period = 'month'; // day | week | month
  String cat = ''; // '' = semua kategori, selain itu id kategori
  String wallet = ''; // '' = semua aset, selain itu id aset
  String shape = 'square'; // square | circle | cloud
  bool aware = false;
  String limit = '200000';
  String imgSafe = '';
  String imgOver = '';
  String lblSafe = '';
  String lblOver = '';

  static Future<WidgetCfg> load() async {
    Future<String> g(String k, String d) async =>
        await HomeWidget.getWidgetData<String>(k, defaultValue: d) ?? d;
    final c = WidgetCfg();
    c.title = await g('w_title', '');
    c.period = await g('w_period', 'month');
    c.cat = await g('w_cat', '');
    c.wallet = await g('w_wallet', '');
    c.shape = await g('w_shape', 'square');
    c.aware = await g('w_aware', '0') == '1';
    c.limit = await g('w_limit', '200000');
    c.imgSafe = await g('w_img_safe', '');
    c.imgOver = await g('w_img_over', '');
    c.lblSafe = await g('w_lbl_safe', '');
    c.lblOver = await g('w_lbl_over', '');
    return c;
  }

  Future<void> save() async {
    final m = <String, String>{
      'w_title': title,
      'w_period': period,
      'w_cat': cat,
      'w_wallet': wallet,
      'w_shape': shape,
      'w_aware': aware ? '1' : '0',
      'w_limit': limit,
      'w_img_safe': imgSafe,
      'w_img_over': imgOver,
      'w_lbl_safe': lblSafe,
      'w_lbl_over': lblOver,
    };
    for (final e in m.entries) {
      await HomeWidget.saveWidgetData<String>(e.key, e.value);
    }
    await WidgetSync.refresh();
  }
}
