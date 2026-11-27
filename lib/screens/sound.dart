import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/native.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';

/// label in YAMNet list -> (Arabic, English, minimum percent)
const _alerts = <String, List<Object>>{
  'Doorbell': ['جرس الباب', 'Doorbell', 45],
  'Ding-dong': ['جرس الباب', 'Doorbell', 45],
  'Knock': ['طرق على الباب', 'Knocking', 45],
  'Siren': ['صفارة إنذار', 'Siren', 50],
  'Police car (siren)': ['سيارة شرطة', 'Police siren', 50],
  'Ambulance (siren)': ['سيارة إسعاف', 'Ambulance siren', 50],
  'Emergency vehicle': ['سيارة طوارئ', 'Emergency vehicle', 50],
  'Smoke detector, smoke alarm': ['جهاز إنذار الدخان', 'Smoke alarm', 40],
  'Fire alarm': ['إنذار حريق', 'Fire alarm', 40],
  'Alarm': ['إنذار', 'Alarm', 50],
  'Alarm clock': ['منبه', 'Alarm clock', 50],
  'Vehicle horn, car horn, honking': ['كلاكس سيارة', 'Car horn', 50],
  'Baby cry, infant cry': ['بكاء طفل', 'Baby crying', 50],
  'Telephone bell ringing': ['رنين تليفون', 'Phone ringing', 50],
  'Ringtone': ['رنين تليفون', 'Phone ringing', 50],
  'Dog': ['كلب', 'Dog', 55],
  'Bark': ['نباح', 'Barking', 55],
  'Glass': ['زجاج', 'Glass', 55],
  'Shatter': ['كسر زجاج', 'Breaking glass', 50],
  'Screaming': ['صراخ', 'Screaming', 50],
  'Water tap, faucet': ['صنبور ماء', 'Running tap', 55],
};

class SoundScreen extends StatefulWidget {
  const SoundScreen({super.key});
  @override
  State<SoundScreen> createState() => _SoundScreenState();
}

class _SoundScreenState extends State<SoundScreen> {
  bool on = false;
  String status = '';
  Timer? t;
  final Map<String, DateTime> lastSaid = {};

  Future<void> _toggle() async {
    if (on) {
      await _stop();
      return;
    }
    final p = await Permission.microphone.request();
    if (!p.isGranted) {
      setState(() => status = tr('لا يوجد إذن للميكروفون.', 'No microphone permission.'));
      Voice.i.speak(status);
      return;
    }
    final ok = await SoundNative.start();
    if (!ok) {
      setState(() => status = tr('تعذر تشغيل التعرف على الأصوات على هذا الجهاز.', 'Sound recognition could not start on this device.'));
      Voice.i.speak(status);
      return;
    }
    setState(() {
      on = true;
      status = tr('أستمع للأصوات. ابقِ هذه الشاشة مفتوحة.', 'Listening for sounds. Keep this screen open.');
    });
    Voice.i.speak(status);
    t = Timer.periodic(const Duration(milliseconds: 900), (_) => _poll());
  }

  Future<void> _poll() async {
    final s = await SoundNative.last();
    if (s.isEmpty || !mounted) return;
    for (final part in s.split(';')) {
      final i = part.lastIndexOf(':');
      if (i < 0) continue;
      final label = part.substring(0, i);
      final pct = int.tryParse(part.substring(i + 1)) ?? 0;
      final a = _alerts[label];
      if (a == null || pct < (a[2] as int)) continue;
      final now = DateTime.now();
      final prev = lastSaid[a[1] as String];
      if (prev != null && now.difference(prev).inSeconds < 10) continue;
      lastSaid[a[1] as String] = now;
      final msg = tr('سمعت: ${a[0]}', 'Heard: ${a[1]}');
      setState(() => status = msg);
      await Voice.i.speak(msg, remember: false);
      break;
    }
  }

  Future<void> _stop() async {
    t?.cancel();
    await SoundNative.stop();
    if (mounted) setState(() {
          on = false;
          status = tr('أوقفت الاستماع.', 'Stopped listening.');
        });
  }

  @override
  void dispose() {
    t?.cancel();
    SoundNative.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('تنبيه الأصوات', 'Sound awareness'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(tr('يستمع للميكروفون على الجهاز فقط ولا يرسل أي صوت. يتعرف على أصوات مثل جرس الباب والطرق والإنذار والصفارات والكلاكس وبكاء الطفل ورنين التليفون.', 'Listens on the device only and sends no audio. Recognises sounds such as doorbell, knocking, alarms, sirens, car horns, baby crying and phone ringing.'), style: const TextStyle(fontSize: 18, height: 1.5)),
        const SizedBox(height: 12),
        WideButton(icon: on ? Icons.stop_circle_rounded : Icons.hearing_rounded, danger: on, label: on ? tr('إيقاف الاستماع', 'Stop listening') : tr('ابدأ الاستماع', 'Start listening'), onTap: _toggle),
        const SizedBox(height: 16),
        Semantics(liveRegion: true, child: Text(status, style: const TextStyle(fontSize: 24, height: 1.5))),
        const SizedBox(height: 16),
        Text(tr('تنبيه: هذا تقدير تقريبي وقد يخطئ أو يفوّت أصواتاً. لا تعتمد عليه للسلامة (الحريق أو الخطر). يعمل والشاشة مفتوحة على هذه الصفحة فقط.', 'Warning: this is an estimate and can be wrong or miss sounds. Do not rely on it for safety (fire or danger). It works only while this screen is open.'), style: const TextStyle(fontSize: 15)),
      ]),
    );
  }
}
