import 'dart:math';
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/arabic.dart';
import '../core/commands.dart';
import '../core/native.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';
import 'learn.dart';
import 'sound.dart';

class AppInfo {
  const AppInfo(this.ar, this.en, this.pkg, this.keys);
  final String ar;
  final String en;
  final String pkg;
  final List<String> keys;
}

const apps = <AppInfo>[
  AppInfo('واتساب', 'WhatsApp', 'com.whatsapp', ['واتساب', 'واتس', 'whatsapp']),
  AppInfo('فيسبوك', 'Facebook', 'com.facebook.katana', ['فيسبوك', 'فيس بوك', 'facebook']),
  AppInfo('ماسنجر', 'Messenger', 'com.facebook.orca', ['ماسنجر', 'messenger']),
  AppInfo('يوتيوب', 'YouTube', 'com.google.android.youtube', ['يوتيوب', 'youtube']),
  AppInfo('تيليجرام', 'Telegram', 'org.telegram.messenger', ['تيليجرام', 'telegram']),
  AppInfo('انستجرام', 'Instagram', 'com.instagram.android', ['انستجرام', 'instagram']),
  AppInfo('تيك توك', 'TikTok', 'com.zhiliaoapp.musically', ['تيك توك', 'tiktok']),
  AppInfo('جيميل', 'Gmail', 'com.google.android.gm', ['جيميل', 'gmail']),
  AppInfo('خرائط جوجل', 'Google Maps', 'com.google.android.apps.maps', ['خرائط جوجل', 'google maps']),
  AppInfo('كروم', 'Chrome', 'com.android.chrome', ['كروم', 'chrome']),
  AppInfo('سبوتيفاي', 'Spotify', 'com.spotify.music', ['سبوتيفاي', 'spotify']),
  AppInfo('انغامي', 'Anghami', 'com.anghami', ['انغامي', 'anghami']),
];

Future<bool> openPackage(String pkg) async {
  try {
    await AndroidIntent(action: 'android.intent.action.MAIN', category: 'android.intent.category.LAUNCHER', package: pkg).launch();
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> openUrl(String u) async {
  try {
    return await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

Future<String> openApp(AppInfo a) async {
  final ok = await openPackage(a.pkg);
  return ok ? tr('فتحت ${a.ar}.', 'Opened ${a.en}.') : tr('${a.ar} غير مثبت على هذا الجهاز.', '${a.en} is not installed on this phone.');
}

Future<String> whatsappCompose(String text) async {
  final u = 'https://wa.me/?text=${Uri.encodeComponent(text)}';
  final ok = await openUrl(u);
  return ok
      ? tr('فتحت واتساب والرسالة جاهزة. اختر الشخص واضغط إرسال بنفسك للتأكيد.', 'Opened WhatsApp with your message ready. Choose the person and press send yourself to confirm.')
      : tr('تعذر فتح واتساب.', 'Could not open WhatsApp.');
}

Future<String> youtubeSearch(String q) async {
  final ok = await openUrl('https://www.youtube.com/results?search_query=${Uri.encodeComponent(q)}');
  return ok ? tr('فتحت بحث يوتيوب عن $q.', 'Opened a YouTube search for $q.') : tr('تعذر فتح يوتيوب.', 'Could not open YouTube.');
}

const jokes = [
  ['واحد بخيل راح المطعم، طلب كوباية مية وقال للجرسون: قيس عليها الحساب.', 'A stingy man asked for a glass of water and told the waiter: put it on my tab.'],
  ['المدرس سأل: مين يقولي إيه أكبر من الفيل؟ التلميذ: ضل الفيل.', 'Teacher: what is bigger than an elephant? Student: the elephant shadow.'],
  ['واحد قال لصاحبه: أنا بحب النوم جداً. قاله: ليه؟ قاله: عشان بشوف فيه ناس مش بشوفهم في الشغل.', 'A man said: I love sleeping. Why? Because I meet people there I never see at work.'],
  ['سألوا نملة: ليه مش بتتعبي؟ قالت: أنا بشتغل في صمت.', 'They asked an ant why she never gets tired. She said: I work in silence.'],
  ['واحد دخل صيدلية وقال: عايز حاجة للنسيان. الصيدلي: تمام، حاضر. وبعدين؟ قاله: وبعدين إيه؟', 'A man asked the pharmacist for something for memory loss. Sure, said the pharmacist. And then? The man said: and then what?'],
  ['قال له: ممكن تكتب بالقلم الرصاص؟ قاله: لا، أنا بكتب بالحبر عشان ما أمسحش كلامي.', 'Can you write in pencil? No, I write in ink so I never take my words back.'],
];

const riddles = [
  ['إيه الحاجة اللي كل ما تاخد منها تكبر؟', 'الحفرة'],
  ['إيه الحاجة اللي بتمشي من غير رجلين وبتبكي من غير عينين؟', 'السحابة'],
  ['إيه الحاجة اللي ليها أسنان ومبتعضش؟', 'المشط'],
  ['إيه الحاجة اللي بتتكلم كل اللغات وملهاش لسان؟', 'الصدى'],
  ['شيء كلما زاد نقص، فما هو؟', 'العمر'],
  ['إيه اللي بيكتب ومبيقراش؟', 'القلم'],
];

const proverbs = [
  ['إن فاتك الميري اتمرغ في ترابه.', 'Egyptian proverb: if you miss the government post, at least roll in its dust.'],
  ['العجلة من الشيطان والتأني من الرحمن.', 'Haste is from the devil, patience is from the merciful.'],
  ['اللي ملوش كبير يشتريله كبير.', 'He who has no elder should buy himself one.'],
  ['القناعة كنز لا يفنى.', 'Contentment is a treasure that never runs out.'],
  ['الصاحب ساحب.', 'A friend pulls you toward his ways.'],
  ['من جد وجد ومن زرع حصد.', 'Who strives, finds; who sows, reaps.'],
];

final _rnd = Random();
int _lastRiddle = -1;

String tellJoke() {
  final j = jokes[_rnd.nextInt(jokes.length)];
  return Settings.i.ar ? j[0] : j[1];
}

String tellRiddle() {
  _lastRiddle = _rnd.nextInt(riddles.length);
  return riddles[_lastRiddle][0] + tr(' قل الإجابة لما تحب.', ' Say the answer when you are ready.');
}

String riddleAnswer() {
  if (_lastRiddle < 0) return tr('لم أسألك لغزاً بعد. قل لغز.', 'I have not asked a riddle yet. Say riddle.');
  return tr('الإجابة: ${riddles[_lastRiddle][1]}', 'The answer is: ${riddles[_lastRiddle][1]}');
}

String tellProverb() {
  final p = proverbs[_rnd.nextInt(proverbs.length)];
  return Settings.i.ar ? p[0] : p[1];
}

const _blocked = ['ارسال', 'ابعت', 'send', 'pay', 'ادفع', 'شراء', 'buy', 'delete', 'احذف', 'مسح', 'تحويل', 'transfer', 'confirm', 'تاكيد'];

Future<String> needAcc() async => tr('خدمة إمكانية الوصول غير مفعلة. افتح الإعدادات وفعّل بصيرة، وبعدها أعد الأمر.', 'The accessibility service is off. Open settings, switch on BASIRA, then ask again.');

Future<String> readNotifications() async {
  if (!await Native.notifEnabled()) {
    return tr('قراءة الإشعارات غير مفعلة. افتح شاشة تفعيلها من تطبيقات والتحكم.', 'Notification reading is off. Open its switch in the Apps and control screen.');
  }
  final l = await Native.notifications();
  if (l.isEmpty) return tr('لا توجد إشعارات جديدة منذ تفعيل الخدمة.', 'No notifications since the service was switched on.');
  final out = <String>[];
  for (final e in l.take(8)) {
    final p = e.split('|');
    out.add('${p[0]}: ${p.length > 1 ? p[1] : ''} ${p.length > 2 ? p.sublist(2).join('|') : ''}');
  }
  return out.join('. ');
}

Future<String> readScreen() async {
  if (!await Native.accEnabled()) return needAcc();
  final t = await Native.screenText();
  if (t == null || t.trim().isEmpty) return tr('لا يوجد نص ظاهر على الشاشة.', 'No readable text on the screen.');
  final lines = t.split('\n');
  return lines.take(60).join('. ');
}

Future<String> clickOn(String what) async {
  final w = normalize(what);
  if (w.isEmpty) return tr('اضغط على ماذا؟', 'Press what?');
  if (has(w, _blocked)) {
    return tr('لأمانك، لا أضغط على الإرسال أو الدفع أو الحذف أو التأكيد. اضغطه بنفسك.', 'For your safety I never press send, pay, delete or confirm. Press it yourself.');
  }
  if (!await Native.accEnabled()) return needAcc();
  final ok = await Native.clickText(what.trim());
  return ok ? tr('ضغطت على $what.', 'Pressed $what.') : tr('لم أجد "$what" على الشاشة.', 'I did not find "$what" on the screen.');
}

void registerAppsCommands() {
  extraHandlers.addAll([
    (raw, n) async {
      // entertainment
      if (has(n, ['نكته', 'نكتة', 'joke', 'funny'])) return tellJoke();
      if (has(n, ['الاجابه', 'الاجابة', 'answer'])) return riddleAnswer();
      if (has(n, ['لغز', 'riddle'])) return tellRiddle();
      if (has(n, ['مثل', 'حكمه', 'proverb'])) return tellProverb();
      if (has(n, ['قران', 'quran'])) return youtubeSearch(tr('قرآن كريم تلاوة', 'Quran recitation'));
      if (has(n, ['اغاني', 'اغنيه', 'موسيقي', 'music', 'song'])) {
        final q = after(raw, n, ['شغل اغنيه', 'شغل اغاني', 'شغل موسيقي', 'play music', 'play song', 'play']);
        return youtubeSearch(q.isEmpty ? tr('أغاني عربية', 'music') : q);
      }
      if (has(n, ['تنبيه الاصوات', 'الاصوات', 'sound awareness', 'listen for sounds'])) {
        await go(const SoundScreen());
        return tr('فتحت تنبيه الأصوات.', 'Opened sound awareness.');
      }
      if (has(n, ['برايل', 'braille', 'تعلم', 'learn'])) {
        await go(const LearnScreen());
        return tr('فتحت التعلم.', 'Opened learning.');
      }
      // reading other apps
      if (has(n, ['اشعارات', 'notifications'])) return readNotifications();
      if (has(n, ['اقرا الشاشه', 'اقرأ الشاشة', 'ايه علي الشاشه', 'read the screen', 'read screen', 'what is on the screen'])) return readScreen();
      if (has(n, ['ارجع', 'رجوع', 'go back'])) {
        if (!await Native.accEnabled()) return needAcc();
        await Native.global('back');
        return tr('رجعت.', 'Went back.');
      }
      if (has(n, ['الشاشه الرئيسيه', 'go home', 'home screen'])) {
        if (!await Native.accEnabled()) return needAcc();
        await Native.global('home');
        return tr('رجعت للشاشة الرئيسية.', 'Went to the home screen.');
      }
      if (has(n, ['انزل', 'scroll down'])) {
        if (!await Native.accEnabled()) return needAcc();
        return await Native.scroll(true) ? tr('نزلت.', 'Scrolled down.') : tr('لا يمكن التمرير هنا.', 'Cannot scroll here.');
      }
      if (has(n, ['اطلع', 'scroll up'])) {
        if (!await Native.accEnabled()) return needAcc();
        return await Native.scroll(false) ? tr('طلعت.', 'Scrolled up.') : tr('لا يمكن التمرير هنا.', 'Cannot scroll here.');
      }
      if (has(n, ['اضغط علي', 'اضغط', 'press ', 'tap ', 'click '])) {
        return clickOn(after(raw, n, ['اضغط علي', 'اضغط', 'press', 'tap', 'click']));
      }
      // whatsapp compose
      if (has(n, ['واتساب', 'whatsapp']) && has(n, ['ابعت', 'ارسل', 'اكتب', 'send', 'write', 'message'])) {
        final body = after(raw, n, ['ابعت رساله', 'ارسل رساله', 'ابعت', 'ارسل', 'اكتب', 'send message', 'send', 'write']);
        final cleaned = body.replaceAll(RegExp(r'(علي|عبر|على|on|via|by|in)? ?(واتساب|whatsapp)'), '').trim();
        if (cleaned.isEmpty) return tr('ماذا تريد أن أكتب في واتساب؟', 'What should I write in WhatsApp?');
        return whatsappCompose(cleaned);
      }
      // youtube search
      if (has(n, ['يوتيوب', 'youtube']) && has(n, ['ابحث', 'search', 'شغل', 'play'])) {
        final q = after(raw, n, ['ابحث عن', 'search for', 'شغل', 'play']);
        return youtubeSearch(q.isEmpty ? '' : q.replaceAll(RegExp(r'(في|علي|on|in)? ?(يوتيوب|youtube)'), '').trim());
      }
      // open apps
      if (has(n, ['افتح', 'شغل', 'open', 'launch', 'start'])) {
        for (final a in apps) {
          if (has(n, a.keys.map(normalize).toList())) return openApp(a);
        }
      }
      return null;
    },
  ]);
}

class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key});
  @override
  State<AppsScreen> createState() => _AppsState();
}

class _AppsState extends State<AppsScreen> {
  bool acc = false;
  bool notif = false;
  String out = '';

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final a = await Native.accEnabled();
    final b = await Native.notifEnabled();
    if (mounted) {
      setState(() {
        acc = a;
        notif = b;
      });
    }
  }

  Future<void> _say(Future<String> f) async {
    final r = await f;
    if (mounted) setState(() => out = r);
    await Voice.i.speak(r);
  }

  void _sayNow(String r) {
    setState(() => out = r);
    Voice.i.speak(r);
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('التطبيقات والترفيه', 'Apps and fun'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(
          tr('أفتح التطبيقات وأجهز الرسائل، وأنت تضغط إرسال بنفسك. لا أرسل أو أدفع أو أحذف نيابة عنك.',
              'I open apps and prepare messages, you press send yourself. I never send, pay or delete for you.'),
          style: const TextStyle(fontSize: 18),
        ),
        const SizedBox(height: 12),
        for (final a in apps) ...[
          WideButton(icon: Icons.open_in_new_rounded, label: tr('افتح ${a.ar}', 'Open ${a.en}'), onTap: () => _say(openApp(a))),
          const SizedBox(height: 10),
        ],
        const Divider(height: 28),
        Text(tr('قراءة التطبيقات الأخرى', 'Reading other apps'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        WideButton(
            icon: Icons.notifications_active_rounded,
            label: notif ? tr('إشعارات مفعلة: اقرأ الإشعارات', 'Notifications on: read them') : tr('تفعيل قراءة الإشعارات (من إعدادات أندرويد)', 'Switch on notification reading (Android settings)'),
            onTap: () async {
              if (notif) {
                _say(readNotifications());
              } else {
                _sayNow(tr('سأفتح الإعدادات. فعّل بصيرة ثم ارجع للتطبيق.', 'Opening settings. Switch on BASIRA, then come back.'));
                await Native.openNotifSettings();
              }
            }),
        const SizedBox(height: 10),
        WideButton(
            icon: Icons.accessibility_new_rounded,
            label: acc ? tr('إمكانية الوصول مفعلة: اقرأ الشاشة', 'Accessibility on: read the screen') : tr('تفعيل قراءة الشاشة والتحكم (من إعدادات أندرويد)', 'Switch on screen reading and control (Android settings)'),
            onTap: () async {
              if (acc) {
                _say(readScreen());
              } else {
                _sayNow(tr('سأفتح الإعدادات. افتح خدمات إمكانية الوصول وفعّل بصيرة، ثم ارجع.', 'Opening settings. Open accessibility services, switch on BASIRA, then come back.'));
                await Native.openAccSettings();
              }
            }),
        const SizedBox(height: 10),
        WideButton(icon: Icons.refresh_rounded, label: tr('تحديث الحالة', 'Refresh status'), onTap: _check),
        const Divider(height: 28),
        Text(tr('ترفيه', 'Entertainment'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        WideButton(icon: Icons.sentiment_very_satisfied_rounded, label: tr('نكتة', 'Joke'), onTap: () => _sayNow(tellJoke())),
        const SizedBox(height: 10),
        WideButton(icon: Icons.psychology_alt_rounded, label: tr('لغز', 'Riddle'), onTap: () => _sayNow(tellRiddle())),
        const SizedBox(height: 10),
        WideButton(icon: Icons.lightbulb_rounded, label: tr('إجابة اللغز', 'Riddle answer'), onTap: () => _sayNow(riddleAnswer())),
        const SizedBox(height: 10),
        WideButton(icon: Icons.format_quote_rounded, label: tr('مثل أو حكمة', 'Proverb'), onTap: () => _sayNow(tellProverb())),
        const SizedBox(height: 10),
        WideButton(icon: Icons.music_note_rounded, label: tr('القرآن الكريم على يوتيوب', 'Quran on YouTube'), onTap: () => _say(youtubeSearch(tr('قرآن كريم تلاوة', 'Quran recitation')))),
        const SizedBox(height: 16),
        if (out.isNotEmpty) Semantics(liveRegion: true, child: Text(out, style: const TextStyle(fontSize: 20))),
      ]),
    );
  }
}
