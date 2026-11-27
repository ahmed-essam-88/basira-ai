import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../screens/about.dart';
import '../screens/assistant.dart';
import '../screens/emergency.dart';
import '../screens/settings_screen.dart';
import '../screens/tools.dart';
import 'arabic.dart';
import 'calc.dart';
import 'db.dart';
import 'settings.dart';
import 'voice.dart';

final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();

typedef Handler = Future<String?> Function(String raw, String n);

bool has(String n, List<String> keys) {
  for (final k in keys) {
    if (n.contains(k)) return true;
  }
  return false;
}

/// Everything after the first matching key (used for "add note X").
String after(String raw, String n, List<String> keys) {
  var t = normalize(raw);
  for (final k in keys) {
    final i = t.indexOf(k);
    if (i >= 0) return t.substring(i + k.length).trim();
  }
  return '';
}

Future<void> go(Widget w) async {
  final s = navKey.currentState;
  if (s == null) return;
  await s.push(MaterialPageRoute(builder: (_) => w));
}

/// Extra handlers registered by feature modules (vision, reading, navigation...).
final List<Handler> extraHandlers = [];

class Commands {
  /// Interprets [raw] and returns the spoken reply. Performs navigation / actions.
  static Future<String> run(String raw) async {
    var n = normalize(raw);
    // strip wake words
    for (final w in ['يا بصيره', 'يا بصيرة', 'بصيره', 'hey basira', 'basira', 'ya basira']) {
      n = n.replaceAll(normalize(w), ' ').trim();
    }
    n = n.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (n.isEmpty) return tr('أنا سامعاك. قولي أي أمر.', 'I am listening. Say a command.');

    for (final h in [..._core, ...extraHandlers]) {
      final r = await h(raw, n);
      if (r != null) return r;
    }
    return tr('مفهمتش الأمر. قول "مساعدة" عشان أقولك أقدر أعمل إيه.', 'I did not understand. Say "help" to hear what I can do.');
  }

  static final List<Handler> _core = [
    (raw, n) async {
      if (has(n, ['كرر', 'اعد', 'repeat', 'say again', 'once more'])) {
        await Voice.i.repeat();
        return '';
      }
      return null;
    },
    (raw, n) async {
      if (has(n, ['اسكت', 'وقف', 'كفايه', 'stop', 'quiet', 'be quiet', 'silence'])) {
        await Voice.i.stop();
        return '';
      }
      return null;
    },
    // calculator
    (raw, n) async {
      if (has(n, ['احسب', 'كام', 'calculate', 'what is', "what's", 'compute']) || RegExp(r'\d').hasMatch(n)) {
        final v = Calc.eval(raw);
        if (v != null) return '${tr('الناتج', 'The result is')} ${Calc.fmt(v)}';
      }
      return null;
    },
    (raw, n) async {
      if (has(n, ['كام الساعه', 'الساعه كام', 'الوقت', 'what time', 'the time', 'time is it']) || n == 'الساعه' || n == 'time') {
        final now = DateTime.now();
        return tr('الساعة ${DateFormat('h:mm a', 'en').format(now).replaceAll('AM', 'صباحاً').replaceAll('PM', 'مساءً')}', 'It is ${DateFormat('h:mm a').format(now)}');
      }
      if (has(n, ['التاريخ', 'اليوم ايه', 'النهارده', 'what day', 'the date', 'today']) || n == 'date') {
        final now = DateTime.now();
        const ad = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
        const am = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
        return tr('النهاردة ${ad[now.weekday - 1]} ${now.day} ${am[now.month - 1]} ${now.year}', 'Today is ${DateFormat('EEEE, MMMM d, y').format(now)}');
      }
      return null;
    },
    (raw, n) async {
      if (has(n, ['بطاريه', 'الشحن', 'battery', 'charge level'])) {
        try {
          final b = Battery();
          final lvl = await b.batteryLevel;
          final st = await b.batteryState;
          final charging = st == BatteryState.charging || st == BatteryState.full;
          return tr('البطارية $lvl في المية${charging ? ' وبتشحن' : ''}', 'Battery is $lvl percent${charging ? ' and charging' : ''}');
        } catch (_) {
          return tr('مقدرتش أقرأ البطارية.', 'I could not read the battery.');
        }
      }
      if (has(n, ['انترنت', 'النت', 'واي فاي', 'wifi', 'internet', 'connection', 'online'])) {
        try {
          final r = await Connectivity().checkConnectivity();
          if (r.contains(ConnectivityResult.wifi)) return tr('متصل بشبكة واي فاي.', 'Connected to Wi-Fi.');
          if (r.contains(ConnectivityResult.mobile)) return tr('متصل بالإنترنت عن طريق شبكة الموبايل.', 'Connected through mobile data.');
          if (r.contains(ConnectivityResult.ethernet)) return tr('متصل بالإنترنت.', 'Connected.');
          return tr('مفيش اتصال بالإنترنت. التطبيق شغال أوفلاين.', 'No internet connection. The app keeps working offline.');
        } catch (_) {
          return tr('مقدرتش أتأكد من الاتصال.', 'I could not check the connection.');
        }
      }
      return null;
    },
    (raw, n) async {
      if (has(n, ['طوارئ', 'استغاثه', 'نجده', 'اسعاف', 'emergency', 'sos'])) {
        await go(const EmergencyScreen());
        return tr('فتحت شاشة الطوارئ.', 'Opened emergency.');
      }
      if (has(n, ['اعدادات', 'settings'])) {
        await go(const SettingsScreen());
        return tr('فتحت الإعدادات.', 'Opened settings.');
      }
      if (has(n, ['ادوات', 'tools'])) {
        await go(const ToolsScreen());
        return tr('فتحت الأدوات.', 'Opened tools.');
      }
      if (has(n, ['عن التطبيق', 'about', 'ماذا يعمل', 'what works'])) {
        await go(const AboutScreen());
        return tr('فتحت صفحة المعلومات والأمان.', 'Opened about and safety.');
      }
      if (has(n, ['الرئيسيه', 'home', 'ارجع', 'back'])) {
        navKey.currentState?.popUntil((r) => r.isFirst);
        return tr('رجعت للرئيسية.', 'Back to home.');
      }
      if (has(n, ['محادثه', 'assistant', 'chat'])) {
        await go(const AssistantScreen());
        return '';
      }
      return null;
    },
    // notes: "اكتب ملاحظة ..." / "note ..."
    (raw, n) async {
      if (has(n, ['ملاحظه', 'سجل', 'note', 'remember that'])) {
        final txt = after(raw, n, ['ملاحظه', 'سجل', 'note', 'remember that']);
        if (txt.isEmpty) {
          await go(const ListScreen(kind: 'note'));
          return tr('فتحت الملاحظات.', 'Opened notes.');
        }
        await Db.i.add(Item(kind: 'note', a: txt));
        return tr('سجلت الملاحظة: $txt', 'Saved note: $txt');
      }
      if (has(n, ['ضيف', 'اشتري', 'قائمه التسوق', 'add', 'shopping', 'buy'])) {
        final txt = after(raw, n, ['ضيف', 'اشتري', 'add', 'buy']).replaceAll('الي قائمه التسوق', '').replaceAll('to shopping list', '').replaceAll('للقائمه', '').trim();
        if (txt.isEmpty) {
          await go(const ListScreen(kind: 'shop'));
          return tr('فتحت قائمة التسوق.', 'Opened shopping list.');
        }
        await Db.i.add(Item(kind: 'shop', a: txt));
        return tr('ضفت $txt لقائمة التسوق.', 'Added $txt to the shopping list.');
      }
      if (has(n, ['مهام', 'مهمه', 'tasks', 'task', 'todo'])) {
        final txt = after(raw, n, ['مهمه', 'task', 'todo']);
        if (txt.isEmpty) {
          await go(const ListScreen(kind: 'task'));
          return tr('فتحت المهام.', 'Opened tasks.');
        }
        await Db.i.add(Item(kind: 'task', a: txt));
        return tr('ضفت المهمة: $txt', 'Added task: $txt');
      }
      return null;
    },
    (raw, n) async {
      if (has(n, ['مساعده', 'ساعدني', 'help', 'what can you do', 'تقدر تعمل'])) {
        return tr(
            'أقدر أقولك الوقت والتاريخ والبطارية والإنترنت، أحسب لك، أسجل ملاحظات ومهام وقائمة تسوق، وأفتح الطوارئ والإعدادات. جرب تقول: كام الساعة، أو: احسب خمسة زائد ثلاثة، أو: ضيف لبن للقائمة.',
            'I can tell the time, date, battery and internet, calculate, save notes, tasks and a shopping list, and open emergency and settings. Try: what time is it, or: calculate 5 plus 3, or: add milk to the list.');
      }
      return null;
    },
  ];
}
