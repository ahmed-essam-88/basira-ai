import 'package:flutter/material.dart';
import '../core/arabic.dart';
import '../core/calc.dart';
import '../core/commands.dart';
import '../core/db.dart';
import '../core/geo.dart';
import '../core/info.dart';
import '../core/phone.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';
import 'emergency.dart';

Future<String> weatherNow() async {
  final p = await Geo.here();
  if (p == null) return Geo.lastError;
  return await Info.weather(p.latitude, p.longitude) ?? tr('لا يوجد إنترنت للطقس.', 'No internet for the weather.');
}

Future<String> prayerNow() async {
  final p = await Geo.here();
  if (p == null) return Geo.lastError;
  final m = await Info.prayers(p.latitude, p.longitude);
  return m == null ? tr('لا يوجد إنترنت لمواقيت الصلاة.', 'No internet for prayer times.') : Info.prayerSentence(m);
}

Future<String> openFinding(Future<bool> ok, String yes, String no) async => await ok ? yes : no;

/// Phone control + daily life hub.
class LifeScreen extends StatefulWidget {
  const LifeScreen({super.key});
  @override
  State<LifeScreen> createState() => _LifeScreenState();
}

class _LifeScreenState extends State<LifeScreen> {
  String out = '';
  final q = TextEditingController();
  bool busy = false;

  Future<void> _say(String t) async {
    if (mounted) setState(() => out = t);
    await Voice.i.speak(t);
  }

  Future<void> _async(Future<String> f) async {
    setState(() => busy = true);
    final r = await f;
    if (mounted) setState(() => busy = false);
    await _say(r);
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('الجوال والحياة اليومية', 'Phone and daily life'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        if (busy) const LinearProgressIndicator(),
        WideButton(icon: Icons.wb_sunny_rounded, label: tr('الطقس الآن', 'Weather now'), onTap: () => _async(weatherNow())),
        const SizedBox(height: 10),
        WideButton(icon: Icons.mosque_rounded, label: tr('مواقيت الصلاة', 'Prayer times'), onTap: () => _async(prayerNow())),
        const SizedBox(height: 10),
        WideButton(icon: Icons.medication_rounded, label: tr('أدويتي وتذكيرات الدواء', 'My medicines and reminders'), onTap: () => go(const MedsScreen())),
        const SizedBox(height: 10),
        WideButton(icon: Icons.payments_rounded, label: tr('المال: إجمالي وباقي وأسعار العملات', 'Money: total, change, exchange rates'), onTap: () => go(const MoneyScreen())),
        const SizedBox(height: 10),
        WideButton(icon: Icons.flashlight_on_rounded, label: tr('تشغيل / إطفاء الكشاف', 'Toggle flashlight'), onTap: () async => _say(await Phone.torch(!Phone.torchOn))),
        const SizedBox(height: 10),
        WideButton(icon: Icons.alarm_add_rounded, label: tr('اضبط منبه (قل الوقت)', 'Set an alarm (say the time)'), onTap: () async {
          final t = await Voice.i.listenOnce();
          if (t == null) return _say(tr('لم أسمع.', 'I did not hear.'));
          _say(await alarmFrom(t));
        }),
        const SizedBox(height: 10),
        WideButton(icon: Icons.timer_rounded, label: tr('اضبط مؤقت (قل المدة)', 'Set a timer (say the length)'), onTap: () async {
          final t = await Voice.i.listenOnce();
          if (t == null) return _say(tr('لم أسمع.', 'I did not hear.'));
          _say(await timerFrom(t));
        }),
        const SizedBox(height: 10),
        TextField(controller: q, style: const TextStyle(fontSize: 18), decoration: InputDecoration(labelText: tr('بحث في الإنترنت أو رقم للاتصال', 'Web search or number to call'))),
        const SizedBox(height: 8),
        WideButton(icon: Icons.search_rounded, label: tr('ابحث في الإنترنت', 'Search the web'), onTap: () async {
          var t = q.text.trim();
          if (t.isEmpty) t = (await Voice.i.listenOnce()) ?? '';
          if (t.isEmpty) return;
          _say(tr('فتحت البحث عن $t', 'Opened a search for $t'));
          await Phone.webSearch(t);
        }),
        const SizedBox(height: 10),
        WideButton(icon: Icons.call_rounded, label: tr('افتح الاتصال بهذا الرقم', 'Open dialer with this number'), onTap: () => dial(q.text.trim())),
        const SizedBox(height: 18),
        Semantics(header: true, child: Text(tr('اختصارات الإعدادات', 'Settings shortcuts'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
        const SizedBox(height: 8),
        for (final s in <List<String>>[
          ['android.settings.ACCESSIBILITY_SETTINGS', 'إعدادات إمكانية الوصول (TalkBack)', 'Accessibility settings (TalkBack)'],
          ['android.settings.WIFI_SETTINGS', 'واي فاي', 'Wi-Fi'],
          ['android.settings.BLUETOOTH_SETTINGS', 'بلوتوث', 'Bluetooth'],
          ['android.settings.SOUND_SETTINGS', 'الصوت والمستوى', 'Sound and volume'],
          ['android.settings.DISPLAY_SETTINGS', 'العرض والسطوع', 'Display and brightness'],
          ['android.settings.LOCATION_SOURCE_SETTINGS', 'الموقع', 'Location'],
        ]) ...[
          WideButton(icon: Icons.settings_suggest_rounded, label: Settings.i.ar ? s[1] : s[2], onTap: () async {
            final ok = await Phone.settings(s[0]);
            if (!ok) _say(tr('تعذر فتح هذه الشاشة. افتحها من إعدادات الهاتف.', 'Could not open that screen. Open it from the phone settings.'));
          }),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        Text(tr('كل إجراء (اتصال، رسالة، منبه) يظهر لك على شاشة النظام لتؤكده بنفسك. لا أرسل شيئاً دون تأكيدك.', 'Every action (call, message, alarm) shows on the system screen for you to confirm. I never send anything without your confirmation.'), style: const TextStyle(fontSize: 14)),
        if (out.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Semantics(liveRegion: true, child: Text(out, style: const TextStyle(fontSize: 18)))),
      ]),
    );
  }
}

Future<String> alarmFrom(String raw, {String msg = ''}) async {
  final n = normalize(westernDigits(raw));
  final t = Phone.parseTime(n);
  if (t == null) return tr('لم أفهم الوقت. قل مثلاً: الساعة سبعة ونص.', 'I did not catch the time. Say for example: 7:30 am.');
  final ok = await Phone.alarm(t[0], t[1], msg.isEmpty ? 'BASIRA' : msg);
  final hh = t[0].toString().padLeft(2, '0');
  final mm = t[1].toString().padLeft(2, '0');
  return ok ? tr('فتحت المنبه على $hh:$mm. أكّد من شاشة الساعة.', 'Opened the alarm for $hh:$mm. Confirm on the clock screen.') : tr('تعذر ضبط المنبه.', 'Could not set the alarm.');
}

Future<String> timerFrom(String raw) async {
  final n = normalize(westernDigits(raw));
  final s = Phone.parseTimerSeconds(n);
  if (s == null) return tr('لم أفهم المدة. قل مثلاً: خمس دقائق.', 'I did not catch the length. Say for example: 5 minutes.');
  final ok = await Phone.timer(s, 'BASIRA');
  return ok ? tr('فتحت مؤقتاً لمدة ${(s / 60).toStringAsFixed(s % 60 == 0 ? 0 : 1)} دقيقة. أكّد من الشاشة.', 'Opened a timer for ${(s / 60).toStringAsFixed(s % 60 == 0 ? 0 : 1)} minutes. Confirm on the screen.') : tr('تعذر ضبط المؤقت.', 'Could not set the timer.');
}

class MedsScreen extends StatefulWidget {
  const MedsScreen({super.key});
  @override
  State<MedsScreen> createState() => _MedsScreenState();
}

class _MedsScreenState extends State<MedsScreen> {
  List<Item> items = [];
  final name = TextEditingController();
  final time = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await Db.i.list('med');
    if (mounted) setState(() => items = l);
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('أدويتي', 'My medicines'),
      actions: [
        IconButton(
            tooltip: tr('اقرأ الكل', 'Read all'),
            icon: const Icon(Icons.volume_up_rounded, size: 30),
            onPressed: () => Voice.i.speak(items.isEmpty ? tr('لا توجد أدوية.', 'No medicines.') : items.map((e) => '${e.a}${e.b.isEmpty ? '' : ' ${tr('الساعة', 'at')} ${e.b}'}').join('. '))),
      ],
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(tr('أنا لا أشخّص ولا أصف أدوية ولا أحسب جرعات. سجّل اسم دوائك ووقته كما وصفه طبيبك، وتحقق منه مع طبيب أو صيدلي.', 'I do not diagnose, prescribe or calculate doses. Record your medicine and time as your doctor described, and verify with a doctor or pharmacist.'), style: const TextStyle(fontSize: 16)))),
        const SizedBox(height: 10),
        TextField(controller: name, style: const TextStyle(fontSize: 18), decoration: InputDecoration(labelText: tr('اسم الدواء', 'Medicine name'))),
        const SizedBox(height: 8),
        TextField(controller: time, keyboardType: TextInputType.datetime, style: const TextStyle(fontSize: 18), decoration: InputDecoration(labelText: tr('الوقت (مثلاً 08:00)', 'Time (e.g. 08:00)'))),
        const SizedBox(height: 8),
        WideButton(icon: Icons.add_rounded, label: tr('إضافة', 'Add'), onTap: () async {
          if (name.text.trim().isEmpty) return;
          await Db.i.add(Item(kind: 'med', a: name.text.trim(), b: time.text.trim()));
          name.clear();
          time.clear();
          _load();
          Voice.i.speak(tr('تمت الإضافة', 'Added'));
        }),
        const SizedBox(height: 14),
        for (final it in items)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${it.a}  ${it.b}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(children: [
                  if (it.b.isNotEmpty)
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                        icon: const Icon(Icons.alarm_add),
                        label: Text(tr('اضبط منبه', 'Set alarm')),
                        onPressed: () async {
                          final r = await alarmFrom(it.b, msg: it.a);
                          Voice.i.speak(r);
                        },
                      ),
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
                      icon: const Icon(Icons.delete),
                      label: Text(tr('حذف', 'Delete')),
                      onPressed: () async {
                        await Db.i.remove(it.id!);
                        _load();
                      },
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        Text(tr('التذكير يتم عبر منبه الساعة في هاتفك: يفتح التطبيق شاشة المنبه وتؤكده أنت.', 'Reminders use your phone clock alarm: the app opens the alarm screen and you confirm it.'), style: const TextStyle(fontSize: 14)),
      ]),
    );
  }
}

class MoneyScreen extends StatefulWidget {
  const MoneyScreen({super.key});
  @override
  State<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends State<MoneyScreen> {
  final prices = TextEditingController();
  final paid = TextEditingController();
  final amount = TextEditingController(text: '100');
  String out = '';
  String cur = 'USD';
  static const curs = ['USD', 'EUR', 'GBP', 'SAR', 'AED', 'KWD'];

  void _say(String t) {
    setState(() => out = t);
    Voice.i.speak(t);
  }

  List<double> _nums(String s) => RegExp(r'\d+(?:[.,]\d+)?').allMatches(westernDigits(s)).map((m) => double.parse(m.group(0)!.replaceAll(',', '.'))).toList();

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('المال', 'Money'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: prices, style: const TextStyle(fontSize: 20), decoration: InputDecoration(labelText: tr('الأسعار (افصل بمسافة أو فاصلة)', 'Prices (separate with spaces or commas)'))),
        const SizedBox(height: 8),
        WideButton(icon: Icons.mic_rounded, label: tr('قل الأسعار', 'Say the prices'), onTap: () async {
          final t = await Voice.i.listenOnce();
          if (t != null) setState(() => prices.text = westernDigits(t));
        }),
        const SizedBox(height: 8),
        TextField(controller: paid, keyboardType: TextInputType.number, style: const TextStyle(fontSize: 20), decoration: InputDecoration(labelText: tr('المبلغ المدفوع (اختياري)', 'Amount paid (optional)'))),
        const SizedBox(height: 8),
        WideButton(icon: Icons.calculate_rounded, label: tr('احسب الإجمالي والباقي', 'Total and change'), onTap: () {
          final ps = _nums(prices.text);
          if (ps.isEmpty) return _say(tr('اكتب الأسعار أولاً.', 'Enter the prices first.'));
          final total = ps.fold<double>(0, (a, b) => a + b);
          var s = tr('الإجمالي ${Calc.fmt(double.parse(total.toStringAsFixed(2)))} جنيه من ${ps.length} أصناف.', 'Total ${Calc.fmt(double.parse(total.toStringAsFixed(2)))} for ${ps.length} items.');
          final pd = _nums(paid.text);
          if (pd.isNotEmpty) {
            final ch = pd.first - total;
            s += ch >= 0 ? tr(' الباقي ${Calc.fmt(double.parse(ch.toStringAsFixed(2)))} جنيه.', ' Change ${Calc.fmt(double.parse(ch.toStringAsFixed(2)))}.') : tr(' المبلغ ناقص ${Calc.fmt(double.parse((-ch).toStringAsFixed(2)))} جنيه.', ' Short by ${Calc.fmt(double.parse((-ch).toStringAsFixed(2)))}.');
          }
          _say(s);
        }),
        const SizedBox(height: 22),
        Semantics(header: true, child: Text(tr('أسعار العملات مقابل الجنيه', 'Exchange rates to EGP'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
        const SizedBox(height: 8),
        TextField(controller: amount, keyboardType: TextInputType.number, style: const TextStyle(fontSize: 20), decoration: InputDecoration(labelText: tr('المبلغ', 'Amount'))),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(initialValue: cur, items: [for (final c in curs) DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 18)))], onChanged: (v) => setState(() => cur = v!), decoration: InputDecoration(labelText: tr('العملة', 'Currency'))),
        const SizedBox(height: 8),
        WideButton(icon: Icons.currency_exchange_rounded, label: tr('حوّل إلى جنيه', 'Convert to EGP'), onTap: () async {
          final r = await Info.rates();
          if (r == null || r['EGP'] == null || r[cur] == null) return _say(tr('لا يوجد إنترنت لأسعار العملات.', 'No internet for exchange rates.'));
          final a = _nums(amount.text);
          if (a.isEmpty) return;
          final egp = a.first / r[cur]! * r['EGP']!;
          _say(tr('${Calc.fmt(a.first)} $cur تساوي تقريباً ${egp.toStringAsFixed(2)} جنيه مصري. السعر مرجعي من open.er-api.com وليس سعر البنك أو السوق.', '${Calc.fmt(a.first)} $cur is about ${egp.toStringAsFixed(2)} EGP. Reference rate from open.er-api.com, not a bank or market price.'));
        }),
        if (out.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: Semantics(liveRegion: true, child: Text(out, style: const TextStyle(fontSize: 22, height: 1.6)))),
        const SizedBox(height: 16),
        Text(tr('للتعرف على فئة الورقة النقدية استخدم الكاميرا الذكية (تخمين فقط، لا يتحقق من أصالتها).', 'To guess a banknote denomination use the Smart camera (guess only, it cannot verify authenticity).'), style: const TextStyle(fontSize: 14)),
      ]),
    );
  }
}

void registerLifeCommands() {
  extraHandlers.addAll([
    (raw, n) async {
      if (has(n, ['الطقس', 'weather', 'temperature', 'الجو'])) return weatherNow();
      if (has(n, ['الصلاه', 'مواقيت', 'اذان', 'prayer', 'adhan'])) return prayerNow();
      if (has(n, ['كشاف', 'فلاش', 'flashlight', 'torch'])) {
        final off = has(n, ['اطفي', 'اقفل', 'off', 'turn off']);
        return Phone.torch(!off);
      }
      if (has(n, ['منبه', 'نبهني', 'صحيني', 'alarm', 'wake me'])) return alarmFrom(raw);
      if (has(n, ['مؤقت', 'تايمر', 'timer'])) return timerFrom(raw);
      if (has(n, ['ابحث عن', 'دور في النت', 'search for', 'google', 'look up'])) {
        final q = after(raw, n, ['ابحث عن', 'search for', 'look up', 'google']);
        if (q.isEmpty) return tr('عن ماذا تريد البحث؟', 'What do you want to search for?');
        await Phone.webSearch(q);
        return tr('فتحت البحث عن $q', 'Opened a search for $q');
      }
      if (has(n, ['اتصل', 'كلم', 'call', 'phone '])) {
        final who = after(raw, n, ['اتصل ب', 'اتصل', 'كلم', 'call', 'phone']).replaceAll(RegExp(r'^(ب|ل)'), '').trim();
        final digits = westernDigits(who).replaceAll(RegExp(r'[^0-9+]'), '');
        if (digits.length >= 3) {
          await dial(digits);
          return tr('فتحت الاتصال بالرقم $digits. اضغط اتصال للتأكيد.', 'Opened the dialer with $digits. Press call to confirm.');
        }
        for (final c in Settings.i.contacts) {
          final p = c.split('|');
          if (who.isNotEmpty && normalize(p.first).contains(who) || (who.isNotEmpty && who.contains(normalize(p.first)))) {
            await dial(p[1]);
            return tr('فتحت الاتصال بـ ${p.first}. اضغط اتصال للتأكيد.', 'Opened the dialer for ${p.first}. Press call to confirm.');
          }
        }
        return tr('لم أجد "$who" في جهات اتصالك المحفوظة داخل التطبيق. أضفه من شاشة الطوارئ أو قل الرقم.', 'I did not find "$who" in the contacts saved in the app. Add it in the emergency screen or say the number.');
      }
      if (has(n, ['ابعت رساله', 'ارسل رساله', 'send message', 'send a message', 'text '])) {
        final body = after(raw, n, ['ابعت رساله', 'ارسل رساله', 'send a message', 'send message']);
        for (final c in Settings.i.contacts) {
          final p = c.split('|');
          if (body.contains(normalize(p.first))) {
            final msg = body.replaceFirst(normalize(p.first), '').replaceAll(RegExp(r'^(ل|الي|to|saying|تقول|وقول)\s*'), '').trim();
            await sendSms(p[1], msg);
            return tr('فتحت رسالة إلى ${p.first}. راجعها واضغط إرسال بنفسك.', 'Opened a message to ${p.first}. Review it and press send yourself.');
          }
        }
        return tr('قل اسم جهة اتصال محفوظة في التطبيق ثم الرسالة.', 'Say a contact saved in the app, then the message.');
      }
      if (has(n, ['واتساب', 'whatsapp'])) {
        await Phone.whatsapp();
        return tr('فتحت واتساب.', 'Opened WhatsApp.');
      }
      if (has(n, ['افتح الاعدادات', 'اعدادات الوصول', 'talkback', 'accessibility'])) {
        await Phone.settings('android.settings.ACCESSIBILITY_SETTINGS');
        return tr('فتحت إعدادات إمكانية الوصول. تفعيل TalkBack يتم من هناك بنفسك.', 'Opened accessibility settings. You turn TalkBack on from there yourself.');
      }
      if (has(n, ['ادويتي', 'دوائي', 'medicines', 'my medicine'])) {
        await go(const MedsScreen());
        return tr('فتحت أدويتي.', 'Opened my medicines.');
      }
      if (has(n, ['الفلوس', 'المال', 'سعر الدولار', 'exchange rate', 'money', 'dollar'])) {
        await go(const MoneyScreen());
        return tr('فتحت شاشة المال.', 'Opened the money screen.');
      }
      if (has(n, ['الجوال', 'الهاتف', 'phone control', 'daily life', 'الحياه اليوميه'])) {
        await go(const LifeScreen());
        return tr('فتحت الجوال والحياة اليومية.', 'Opened phone and daily life.');
      }
      return null;
    },
  ]);
}

