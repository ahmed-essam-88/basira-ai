import 'package:flutter/material.dart';
import '../core/db.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Settings get s => Settings.i;

  Widget _slider(String label, double v, double min, double max, ValueChanged<double> on) => Semantics(
        label: label,
        value: v.toStringAsFixed(2),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          Slider(value: v, min: min, max: max, divisions: 10, label: v.toStringAsFixed(2), onChanged: on, onChangeEnd: (_) async {
            await s.save();
            Voice.i.speak(tr('هذا هو صوتي بهذه السرعة.', 'This is how I sound now.'));
          }),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('الإعدادات', 'Settings'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        SwitchListTile(
          title: const Text('العربية / English', style: TextStyle(fontSize: 19)),
          subtitle: Text(s.ar ? 'اللغة: عربي (مصري/فصحى)' : 'Language: English'),
          value: s.ar,
          onChanged: (v) async {
            s.ar = v;
            await s.save();
            setState(() {});
            Voice.i.speak(tr('تم تغيير اللغة إلى العربية.', 'Language changed to English.'));
          },
        ),
        _slider(tr('سرعة الكلام', 'Speech speed'), s.rate, 0.2, 1.0, (v) => setState(() => s.rate = v)),
        _slider(tr('مستوى الصوت', 'Speech volume'), s.volume, 0.2, 1.0, (v) => setState(() => s.volume = v)),
        _slider(tr('حدة الصوت', 'Voice pitch'), s.pitch, 0.5, 1.5, (v) => setState(() => s.pitch = v)),
        _slider(tr('حجم الخط', 'Text size'), s.textScale, 0.8, 1.8, (v) => setState(() => s.textScale = v)),
        SwitchListTile(title: Text(tr('تباين عالٍ (أصفر على أسود)', 'High contrast (yellow on black)'), style: const TextStyle(fontSize: 19)), value: s.highContrast, onChanged: (v) async {
          s.highContrast = v;
          await s.save();
          setState(() {});
        }),
        SwitchListTile(title: Text(tr('اهتزاز عند اللمس', 'Haptic feedback'), style: const TextStyle(fontSize: 19)), value: s.haptics, onChanged: (v) async {
          s.haptics = v;
          await s.save();
          setState(() {});
        }),
        SwitchListTile(
          title: Text(tr('التطبيق يتكلم بصوته', 'App speaks with its own voice'), style: const TextStyle(fontSize: 19)),
          subtitle: Text(tr('أوقفه إذا كنت تستخدم TalkBack وحده', 'Turn off if you use TalkBack only')),
          value: s.speakByApp,
          onChanged: (v) async {
            s.speakByApp = v;
            await s.save();
            setState(() {});
          },
        ),
        const SizedBox(height: 12),
        WideButton(icon: Icons.record_voice_over_rounded, label: tr('جرّب الصوت', 'Test voice'), onTap: () => Voice.i.speak(tr('مرحباً، أنا بصيرة. عالمك بلا حدود.', 'Hello, I am Basira. Your world, without limits.'))),
        const SizedBox(height: 24),
        WideButton(icon: Icons.delete_forever_rounded, danger: true, label: tr('احذف كل بياناتي من الجهاز', 'Delete all my data from this device'), onTap: () async {
          final ok = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: Text(tr('تأكيد الحذف', 'Confirm deletion')),
              content: Text(tr('سيتم حذف الملاحظات والمهام والقوائم وجهات الطوارئ. لا يمكن التراجع.', 'Notes, tasks, lists and emergency contacts will be deleted. This cannot be undone.')),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('إلغاء', 'Cancel'))),
                TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('احذف', 'Delete'))),
              ],
            ),
          );
          if (ok == true) {
            await Db.i.wipeAll();
            s.contacts = [];
            await s.save();
            if (mounted) toast(context, tr('تم الحذف', 'Deleted'));
            Voice.i.speak(tr('تم حذف كل البيانات.', 'All data deleted.'));
          }
        }),
      ]),
    );
  }
}
