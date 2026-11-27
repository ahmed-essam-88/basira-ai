import 'package:flutter/material.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';

/// Honest capability list: working / limited / not available.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final rows = <List<String>>[
      ['✔', tr('المساعد الصوتي والأوامر (عربي/إنجليزي)', 'Voice assistant and commands (Arabic/English)'), tr('يعتمد على خدمة Google للكلام في هاتفك', 'Uses your phone Google speech service')],
      ['✔', tr('ملاحظات، مهام، تسوق، مذكرات، أين وضعت أغراضي', 'Notes, tasks, shopping, diary, where I put things'), tr('محلية على الجهاز', 'Stored on device')],
      ['✔', tr('حاسبة ومحول وحدات وحالة الجهاز', 'Calculator, unit converter, device status'), ''],
      ['✔', tr('الطوارئ: فتح الاتصال بـ 123/122/180 وجهات اتصالك', 'Emergency: opens dialer for 123/122/180 and your contacts'), tr('أنت تضغط اتصال بنفسك', 'You press call yourself')],
    ];
    return Page(
      title: tr('عن التطبيق والأمان', 'About and safety'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(tr('بصيرة ليست بديلاً عن العصا البيضاء أو كلب الإرشاد. لا تعتمد على التطبيق وحده لعبور الطريق أو لاكتشاف العوائق. تقديرات الكاميرا والـ GPS قد تكون خاطئة. لا يشخّص أمراضاً ولا يصف أدوية. لم يُختبر التطبيق بعد مع مستخدمين مكفوفين، فلا ندّعي أنه متاح بالكامل.',
            'Basira does not replace a white cane or guide dog. Never rely on it alone to cross roads or detect obstacles. Camera and GPS estimates can be wrong. It does not diagnose or prescribe. It has not yet been tested with blind users, so we do not claim full accessibility.'),
            style: const TextStyle(fontSize: 18, height: 1.6)),
        const SizedBox(height: 16),
        Semantics(header: true, child: Text(tr('ما يعمل الآن', 'What works now'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
        for (final r in rows)
          ListTile(leading: Text(r[0], style: const TextStyle(fontSize: 26)), title: Text(r[1], style: const TextStyle(fontSize: 18)), subtitle: r[2].isEmpty ? null : Text(r[2])),
        const SizedBox(height: 12),
        WideButton(icon: Icons.volume_up_rounded, label: tr('اقرأ لي هذا', 'Read this to me'), onTap: () => Voice.i.speak(rows.map((r) => r[1]).join('. '))),
      ]),
    );
  }
}
