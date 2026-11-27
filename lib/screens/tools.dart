import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import '../core/calc.dart';
import '../core/commands.dart';
import '../core/db.dart';
import '../core/settings.dart';
import '../core/units.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      BigTile(icon: Icons.sticky_note_2_rounded, label: tr('ملاحظات', 'Notes'), hint: tr('اكتب أو قل ملاحظة', 'Write or dictate notes'), onTap: () => go(const ListScreen(kind: 'note'))),
      BigTile(icon: Icons.checklist_rounded, label: tr('المهام', 'Tasks'), hint: tr('قائمة المهام', 'Task list'), onTap: () => go(const ListScreen(kind: 'task'))),
      BigTile(icon: Icons.shopping_cart_rounded, label: tr('قائمة التسوق', 'Shopping list'), hint: tr('قائمة التسوق بالصوت', 'Voice shopping list'), onTap: () => go(const ListScreen(kind: 'shop'))),
      BigTile(icon: Icons.manage_search_rounded, label: tr('أين وضعت أغراضي', 'Where I put things'), hint: tr('تذكر مكان الأغراض', 'Remember where objects are'), onTap: () => go(const ListScreen(kind: 'object'))),
      BigTile(icon: Icons.mic_external_on_rounded, label: tr('مذكرات صوتية', 'Voice diary'), hint: tr('سجل مذكراتك بالصوت', 'Dictate diary entries'), onTap: () => go(const ListScreen(kind: 'diary'))),
      BigTile(icon: Icons.calculate_rounded, label: tr('حاسبة', 'Calculator'), hint: tr('حاسبة بالصوت', 'Voice calculator'), onTap: () => go(const CalcScreen())),
      BigTile(icon: Icons.swap_horiz_rounded, label: tr('محول الوحدات', 'Unit converter'), hint: tr('طول ووزن وحجم وحرارة', 'Length, weight, volume, temperature'), onTap: () => go(const ConverterScreen())),
      BigTile(icon: Icons.phone_android_rounded, label: tr('حالة الجهاز', 'Device status'), hint: tr('الوقت والبطارية والإنترنت', 'Time, battery, internet'), onTap: () => go(const StatusScreen())),
    ];
    return AppPage(
      title: tr('الأدوات', 'Tools'),
      child: GridView.count(padding: const EdgeInsets.all(14), crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.05, children: items),
    );
  }
}

class ListScreen extends StatefulWidget {
  const ListScreen({super.key, required this.kind});
  final String kind;
  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  List<Item> items = [];
  final ctl = TextEditingController();
  final ctl2 = TextEditingController();

  String get title => switch (widget.kind) {
        'note' => tr('الملاحظات', 'Notes'),
        'task' => tr('المهام', 'Tasks'),
        'shop' => tr('قائمة التسوق', 'Shopping list'),
        'object' => tr('أين وضعت أغراضي', 'Where I put things'),
        'diary' => tr('المذكرات الصوتية', 'Voice diary'),
        'med' => tr('الأدوية', 'Medicines'),
        'place' => tr('الأماكن المحفوظة', 'Saved places'),
        _ => widget.kind,
      };
  bool get checkable => widget.kind == 'task' || widget.kind == 'shop' || widget.kind == 'med';
  bool get twoFields => widget.kind == 'object' || widget.kind == 'med';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await Db.i.list(widget.kind);
    if (mounted) setState(() => items = l);
  }

  Future<void> _add(String a, [String b = '']) async {
    if (a.trim().isEmpty) return;
    await Db.i.add(Item(kind: widget.kind, a: a.trim(), b: b.trim()));
    ctl.clear();
    ctl2.clear();
    await _load();
    await Voice.i.speak(tr('تمت الإضافة', 'Added'));
  }

  Future<void> _dictate() async {
    final t = await Voice.i.listenOnce();
    if (t == null) return;
    if (twoFields) {
      // "keys on the table" style: split at first "في/على/in/on" if present
      final m = RegExp(r'^(.*?)\s+(في|على|فوق|تحت|in|on|under|at)\s+(.*)$').firstMatch(t);
      if (m != null) {
        await _add(m.group(1)!, m.group(3)!);
        return;
      }
    }
    await _add(t);
  }

  Future<void> _readAll() async {
    if (items.isEmpty) {
      await Voice.i.speak(tr('القائمة فاضية.', 'The list is empty.'));
      return;
    }
    final parts = <String>[];
    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      final b = it.b.isEmpty ? '' : (widget.kind == 'object' ? ' ${tr('في', 'at')} ${it.b}' : ' ${it.b}');
      parts.add('${i + 1}. ${it.a}$b${it.done ? tr(' (تم)', ' (done)') : ''}');
    }
    await Voice.i.speak(parts.join('. '));
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: title,
      actions: [
        IconButton(tooltip: tr('اقرأ الكل', 'Read all'), icon: const Icon(Icons.volume_up_rounded, size: 30), onPressed: _readAll),
        if (checkable) IconButton(tooltip: tr('احذف المنجز', 'Clear done'), icon: const Icon(Icons.cleaning_services_rounded, size: 28), onPressed: () async {
          await Db.i.clearDone(widget.kind);
          _load();
        }),
      ],
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Row(children: [
              Expanded(child: TextField(controller: ctl, style: const TextStyle(fontSize: 18), decoration: InputDecoration(hintText: widget.kind == 'object' ? tr('الشيء (مثلاً: المفاتيح)', 'Item (e.g. keys)') : tr('اكتب هنا', 'Type here')), onSubmitted: (v) => twoFields ? null : _add(v))),
              const SizedBox(width: 8),
              Semantics(button: true, label: tr('إملاء بالصوت', 'Dictate'), excludeSemantics: true, onTap: _dictate, child: SizedBox(width: 60, height: 60, child: FloatingActionButton(heroTag: 'dict', onPressed: _dictate, child: const Icon(Icons.mic)))),
            ]),
            if (twoFields) ...[
              const SizedBox(height: 8),
              TextField(controller: ctl2, style: const TextStyle(fontSize: 18), decoration: InputDecoration(hintText: widget.kind == 'object' ? tr('المكان (مثلاً: على المكتب)', 'Place (e.g. on the desk)') : tr('الوقت أو الملاحظة', 'Time or note'))),
              const SizedBox(height: 8),
              WideButton(icon: Icons.add_rounded, label: tr('إضافة', 'Add'), onTap: () => _add(ctl.text, ctl2.text)),
            ] else
              Padding(padding: const EdgeInsets.only(top: 8), child: WideButton(icon: Icons.add_rounded, label: tr('إضافة', 'Add'), onTap: () => _add(ctl.text))),
          ]),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(child: Text(tr('لا يوجد شيء بعد.', 'Nothing yet.'), style: const TextStyle(fontSize: 20)))
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (c, i) {
                    final it = items[i];
                    return Dismissible(
                      key: ValueKey(it.id),
                      onDismissed: (_) async {
                        await Db.i.remove(it.id!);
                        _load();
                      },
                      background: Container(color: Colors.red),
                      child: Semantics(
                        label: '${it.a}${it.b.isEmpty ? '' : ', ${it.b}'}${it.done ? tr(', تم', ', done') : ''}',
                        hint: tr('اضغط مرتين للتبديل، اضغط مطولاً للحذف', 'Double tap to toggle, long press to delete'),
                        excludeSemantics: true,
                        child: ListTile(
                          minTileHeight: 64,
                          leading: checkable ? Icon(it.done ? Icons.check_circle : Icons.radio_button_unchecked, size: 30) : null,
                          title: Text(it.a, style: TextStyle(fontSize: 19, decoration: it.done ? TextDecoration.lineThrough : null)),
                          subtitle: it.b.isEmpty ? null : Text(it.b, style: const TextStyle(fontSize: 16)),
                          onTap: checkable
                              ? () async {
                                  it.done = !it.done;
                                  await Db.i.update(it);
                                  _load();
                                }
                              : () => Voice.i.speak('${it.a} ${it.b}'),
                          onLongPress: () async {
                            await Db.i.remove(it.id!);
                            _load();
                            Voice.i.speak(tr('تم الحذف', 'Deleted'));
                          },
                        ),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

class CalcScreen extends StatefulWidget {
  const CalcScreen({super.key});
  @override
  State<CalcScreen> createState() => _CalcScreenState();
}

class _CalcScreenState extends State<CalcScreen> {
  final ctl = TextEditingController();
  String result = '';

  void _go(String t) {
    final v = Calc.eval(t);
    final r = v == null ? tr('لم أفهم العملية', 'Could not read that expression') : '${tr('الناتج', 'Result')}: ${Calc.fmt(v)}';
    setState(() => result = r);
    Voice.i.speak(r);
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('حاسبة', 'Calculator'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: ctl, style: const TextStyle(fontSize: 22), decoration: InputDecoration(hintText: tr('مثلاً: 12 × 4 + 3', 'e.g. 12 * 4 + 3')), onSubmitted: _go),
        const SizedBox(height: 12),
        WideButton(icon: Icons.mic_rounded, label: tr('قل العملية', 'Say the calculation'), onTap: () async {
          final t = await Voice.i.listenOnce();
          if (t != null) {
            ctl.text = t;
            _go(t);
          }
        }),
        const SizedBox(height: 12),
        WideButton(icon: Icons.equalizer_rounded, label: tr('احسب', 'Calculate'), onTap: () => _go(ctl.text)),
        const SizedBox(height: 20),
        Semantics(liveRegion: true, child: Text(result, textAlign: TextAlign.center, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800))),
      ]),
    );
  }
}

class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key});
  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  final ctl = TextEditingController(text: '1');
  UnitDef from = units[0];
  UnitDef to = units[1];
  String result = '';

  String _n(UnitDef u) => Settings.i.ar ? u.ar : u.en;

  void _calc() {
    final v = double.tryParse(ctl.text.replaceAll(',', '.'));
    if (v == null) {
      setState(() => result = tr('اكتب رقماً', 'Enter a number'));
      return;
    }
    final r = convert(v, from, to);
    final txt = r == null ? tr('الوحدتان من نوعين مختلفين', 'These units are not compatible') : '${Calc.fmt(v)} ${_n(from)} = ${Calc.fmt(double.parse(r.toStringAsFixed(6)))} ${_n(to)}';
    setState(() => result = txt);
    Voice.i.speak(txt);
  }

  Widget _drop(UnitDef value, String label, ValueChanged<UnitDef> on) => Semantics(
        label: label,
        child: DropdownButtonFormField<UnitDef>(
          initialValue: value,
          decoration: InputDecoration(labelText: label),
          items: [for (final u in units) DropdownMenuItem(value: u, child: Text(_n(u), style: const TextStyle(fontSize: 18)))],
          onChanged: (u) => on(u!),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('محول الوحدات', 'Unit converter'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: ctl, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: const TextStyle(fontSize: 22), decoration: InputDecoration(labelText: tr('القيمة', 'Value'))),
        const SizedBox(height: 12),
        _drop(from, tr('من', 'From'), (u) => setState(() => from = u)),
        const SizedBox(height: 12),
        _drop(to, tr('إلى', 'To'), (u) => setState(() => to = u)),
        const SizedBox(height: 16),
        WideButton(icon: Icons.swap_horiz_rounded, label: tr('حوّل', 'Convert'), onTap: _calc),
        const SizedBox(height: 20),
        Semantics(liveRegion: true, child: Text(result, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
      ]),
    );
  }
}

class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});
  Future<String> _read() async {
    final now = DateTime.now();
    String bat = '?';
    try {
      bat = '${await Battery().batteryLevel}%';
    } catch (_) {}
    String net = '?';
    try {
      final r = await Connectivity().checkConnectivity();
      net = r.contains(ConnectivityResult.none) ? tr('غير متصل', 'Offline') : tr('متصل', 'Online');
    } catch (_) {}
    String two(int v) => v.toString().padLeft(2, '0');
    return '${tr('الوقت', 'Time')}: ${two(now.hour)}:${two(now.minute)}\n${tr('التاريخ', 'Date')}: ${now.year}-${two(now.month)}-${two(now.day)}\n${tr('البطارية', 'Battery')}: $bat\n${tr('الإنترنت', 'Internet')}: $net';
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('حالة الجهاز', 'Device status'),
      child: FutureBuilder<String>(
        future: _read(),
        builder: (c, s) {
          final t = s.data ?? tr('جاري القراءة...', 'Reading...');
          if (s.hasData) Voice.i.speak(t.replaceAll('\n', '. '));
          return Center(child: Padding(padding: const EdgeInsets.all(20), child: Semantics(liveRegion: true, child: Text(t, style: const TextStyle(fontSize: 26, height: 1.8)))));
        },
      ),
    );
  }
}
