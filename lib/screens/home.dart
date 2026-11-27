import 'package:flutter/material.dart';
import '../core/commands.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'about.dart';
import 'assistant.dart';
import 'camera_screen.dart';
import 'reading.dart';
import 'nav_screen.dart';
import 'apps.dart';
import 'learn.dart';
import 'models.dart';
import 'sound.dart';
import 'life.dart';
import 'emergency.dart';
import 'settings_screen.dart';
import 'tools.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool busy = false;
  String heard = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Voice.i.speak(tr('أهلاً بك في بصيرة. اضغط الزر الكبير في الأعلى وتحدث. أو اختر من القائمة.', 'Welcome to Basira. Press the big button at the top and speak, or choose from the menu.'));
    });
  }

  Future<void> _talk() async {
    if (busy) return;
    setState(() {
      busy = true;
      heard = '';
    });
    final text = await Voice.i.listenOnce(onPartial: (p) => setState(() => heard = p));
    if (text != null) {
      setState(() => heard = text);
      final reply = await Commands.run(text);
      if (reply.isNotEmpty) await Voice.i.speak(reply);
    } else {
      await Voice.i.speak(tr('مسمعتش حاجة. جرب تاني.', 'I did not hear anything. Try again.'));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final hc = Settings.i.highContrast;
    final tiles = <Widget>[
      BigTile(icon: Icons.chat_bubble_rounded, label: tr('المساعد الصوتي', 'Voice assistant'), hint: tr('محادثة صوتية مع بصيرة', 'Talk with Basira'), onTap: () => go(const AssistantScreen())),
      BigTile(icon: Icons.photo_camera_rounded, label: tr('الكاميرا الذكية', 'Smart camera'), hint: tr('وصف المحيط وقراءة النص والألوان والمنتجات', 'Describe surroundings, read text, colours, products'), onTap: () => go(const CameraScreen())),
      BigTile(icon: Icons.menu_book_rounded, label: tr('القراءة', 'Reading'), hint: tr('قراءة الصفحات والنصوص', 'Read pages and text'), onTap: () => go(const ReadingScreen())),
      BigTile(icon: Icons.explore_rounded, label: tr('الملاحة', 'Navigation'), hint: tr('موقعي وأقرب صيدلية والتوجيه سيراً', 'My location, nearest pharmacy, walking guidance'), onTap: () => go(const NavScreen())),
      BigTile(icon: Icons.home_work_rounded, label: tr('الجوال والحياة اليومية', 'Phone and daily life'), hint: tr('الطقس والصلاة والأدوية والمال والمنبه والكشاف', 'Weather, prayer, medicines, money, alarm, flashlight'), onTap: () => go(const LifeScreen())),
      BigTile(icon: Icons.apps_outage_rounded, label: tr('التطبيقات والترفيه', 'Apps and fun'), hint: tr('واتساب وفيسبوك وقراءة الإشعارات والشاشة ونكت', 'WhatsApp, Facebook, read notifications and screen, jokes'), onTap: () => go(const AppsScreen())),
      BigTile(icon: Icons.hearing_rounded, label: tr('تنبيه الأصوات', 'Sound awareness'), hint: tr('جرس الباب والإنذار والصفارات (تقريبي)', 'Doorbell, alarms, sirens (approximate)'), onTap: () => go(const SoundScreen())),
      BigTile(icon: Icons.school_rounded, label: tr('التعلم', 'Learning'), hint: tr('برايل وإيماءات القارئ الصوتي', 'Braille and screen reader gestures'), onTap: () => go(const LearnScreen())),
      BigTile(icon: Icons.emergency_rounded, label: tr('الطوارئ', 'Emergency'), hint: tr('اتصال بالإسعاف والشرطة وجهات الطوارئ', 'Call ambulance, police, emergency contacts'), color: const Color(0xFFFF5252), onTap: () => go(const EmergencyScreen())),
      BigTile(icon: Icons.apps_rounded, label: tr('الأدوات', 'Tools'), hint: tr('ملاحظات ومهام وتسوق وحاسبة ومحول وحالة الجهاز', 'Notes, tasks, shopping, calculator, converter, device status'), onTap: () => go(const ToolsScreen())),
      BigTile(icon: Icons.download_for_offline_rounded, label: tr('النماذج بدون إنترنت', 'Offline models'), hint: tr('ما يعمل بدون إنترنت وتنزيل الترجمة', 'What works offline, translation download'), onTap: () => go(const ModelsScreen())),
      BigTile(icon: Icons.settings_rounded, label: tr('الإعدادات', 'Settings'), hint: tr('الصوت واللغة والتباين', 'Voice, language, contrast'), onTap: () => go(const SettingsScreen())),
      BigTile(icon: Icons.verified_user_rounded, label: tr('عن التطبيق والأمان', 'About and safety'), hint: tr('ما يعمل وما لا يعمل وتنبيهات الأمان', 'What works, limits, safety notes'), onTap: () => go(const AboutScreen())),
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.asset('assets/icon/icon_512.png', width: 64, height: 64, semanticLabel: tr('شعار بصيرة', 'Basira logo'))),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Semantics(header: true, child: const Text('BASIRA AI  بصيرة', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
                Text('Your World, Without Limits.', style: TextStyle(fontSize: 14, color: hc ? Colors.white70 : const Color(0xFF9CC8FF))),
              ]),
            ),
          ]),
          const SizedBox(height: 18),
          Semantics(
            button: true,
            label: busy ? tr('أنا أستمع', 'Listening') : tr('اضغط وتحدث', 'Press and speak'),
            hint: tr('قل مثلاً: كم الساعة، أو: ما نسبة البطارية', 'For example say: what time is it, or: battery level'),
            excludeSemantics: true,
            onTap: _talk,
            child: GestureDetector(
              onTap: _talk,
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(colors: hc ? [const Color(0xFFFFE600), const Color(0xFFFFE600)] : [electric, const Color(0xFF0B5FD1)]),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(busy ? Icons.hearing_rounded : Icons.mic_rounded, size: 64, color: hc ? Colors.black : Colors.white),
                  const SizedBox(height: 6),
                  Text(busy ? (heard.isEmpty ? tr('أستمع...', 'Listening...') : heard) : tr('اضغط وتحدث', 'Press and speak'),
                      maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: hc ? Colors.black : Colors.white)),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.05, children: tiles),
        ]),
      ),
    );
  }
}
