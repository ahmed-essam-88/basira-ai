import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';

Future<bool> dial(String number) async {
  try {
    return await launchUrl(Uri(scheme: 'tel', path: number));
  } catch (_) {
    return false;
  }
}

Future<bool> sendSms(String number, String body) async {
  try {
    return await launchUrl(Uri(scheme: 'sms', path: number, queryParameters: {'body': body}));
  } catch (_) {
    return false;
  }
}

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});
  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Voice.i.speak(tr('شاشة الطوارئ. الأزرار الحمراء تفتح الاتصال، وأنت تضغط زر الاتصال بنفسك.', 'Emergency screen. The red buttons open the dialer, and you press call yourself.'));
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Settings.i;
    return AppPage(
      title: tr('الطوارئ', 'Emergency'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Semantics(
          liveRegion: true,
          child: Text(tr('أرقام الطوارئ في مصر. الزر يفتح تطبيق الاتصال برقم جاهز، وعليك الضغط على اتصال.', 'Egypt emergency numbers. Each button opens the phone dialer with the number ready; you press call.'), style: const TextStyle(fontSize: 16)),
        ),
        const SizedBox(height: 12),
        WideButton(icon: Icons.local_hospital_rounded, label: tr('إسعاف 123', 'Ambulance 123'), danger: true, onTap: () => dial('123')),
        const SizedBox(height: 10),
        WideButton(icon: Icons.local_police_rounded, label: tr('شرطة 122', 'Police 122'), danger: true, onTap: () => dial('122')),
        const SizedBox(height: 10),
        WideButton(icon: Icons.local_fire_department_rounded, label: tr('مطافئ 180', 'Fire 180'), danger: true, onTap: () => dial('180')),
        const SizedBox(height: 20),
        Semantics(header: true, child: Text(tr('جهات اتصال الطوارئ الخاصة بي', 'My emergency contacts'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
        const SizedBox(height: 8),
        for (var i = 0; i < s.contacts.length; i++) _contactRow(i),
        const SizedBox(height: 12),
        TextField(controller: name, style: const TextStyle(fontSize: 18), decoration: InputDecoration(labelText: tr('الاسم', 'Name'))),
        const SizedBox(height: 8),
        TextField(controller: phone, keyboardType: TextInputType.phone, style: const TextStyle(fontSize: 18), decoration: InputDecoration(labelText: tr('رقم الهاتف', 'Phone number'))),
        const SizedBox(height: 8),
        WideButton(
          icon: Icons.person_add_rounded,
          label: tr('إضافة جهة اتصال', 'Add contact'),
          onTap: () async {
            if (name.text.trim().isEmpty || phone.text.trim().isEmpty) {
              Voice.i.speak(tr('اكتب الاسم والرقم.', 'Enter name and number.'));
              return;
            }
            s.contacts.add('${name.text.trim().replaceAll('|', ' ')}|${phone.text.trim()}');
            await s.save();
            name.clear();
            phone.clear();
            setState(() {});
            Voice.i.speak(tr('تم الحفظ على الجهاز فقط.', 'Saved on this device only.'));
          },
        ),
      ]),
    );
  }

  Widget _contactRow(int i) {
    final parts = Settings.i.contacts[i].split('|');
    final n = parts.first;
    final p = parts.length > 1 ? parts[1] : '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$n  $p', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(0, 52)), onPressed: () => dial(p), icon: const Icon(Icons.call), label: Text(tr('اتصال', 'Call')))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)), onPressed: () async {
              Settings.i.contacts.removeAt(i);
              await Settings.i.save();
              setState(() {});
            }, icon: const Icon(Icons.delete), label: Text(tr('حذف', 'Delete')))),
          ]),
        ]),
      ),
    );
  }
}
