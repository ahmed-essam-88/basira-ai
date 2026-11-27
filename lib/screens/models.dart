import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';

/// Shows which offline models the app uses and lets the user manage the downloadable ones.
class ModelsScreen extends StatefulWidget {
  const ModelsScreen({super.key});
  @override
  State<ModelsScreen> createState() => _ModelsScreenState();
}

class _ModelsScreenState extends State<ModelsScreen> {
  final mgr = OnDeviceTranslatorModelManager();
  bool? arModel;
  bool busy = false;
  String out = '';

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    try {
      final b = await mgr.isModelDownloaded(TranslateLanguage.arabic.bcpCode);
      if (mounted) setState(() => arModel = b);
    } catch (_) {
      if (mounted) setState(() => arModel = null);
    }
  }

  Future<void> _download() async {
    setState(() => busy = true);
    String r;
    try {
      final ok = await mgr.downloadModel(TranslateLanguage.arabic.bcpCode, isWifiRequired: false);
      r = ok ? tr('تم تنزيل نموذج الترجمة للعربية.', 'Arabic translation model downloaded.') : tr('فشل التنزيل. تحقق من الإنترنت.', 'Download failed. Check the internet.');
    } catch (_) {
      r = tr('فشل التنزيل. تحقق من الإنترنت.', 'Download failed. Check the internet.');
    }
    await _check();
    if (mounted) setState(() {
          busy = false;
          out = r;
        });
    Voice.i.speak(r);
  }

  Future<void> _delete() async {
    try {
      await mgr.deleteModel(TranslateLanguage.arabic.bcpCode);
    } catch (_) {}
    await _check();
    final r = tr('حذفت نموذج الترجمة.', 'Translation model deleted.');
    if (mounted) setState(() => out = r);
    Voice.i.speak(r);
  }

  @override
  Widget build(BuildContext context) {
    final state = arModel == null ? tr('غير معروف', 'unknown') : (arModel! ? tr('منزّل', 'downloaded') : tr('غير منزّل', 'not downloaded'));
    return AppPage(
      title: tr('النماذج بدون إنترنت', 'Offline models'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        if (busy) const LinearProgressIndicator(),
        Text(tr('داخل التطبيق دائماً: كشف الأشياء، وصف الصور، قراءة الإنجليزي، الباركود (ML Kit)، قراءة العربي (Tesseract)، التعرف على الأصوات (YAMNet). كلها تعمل بدون إنترنت.', 'Always inside the app: object detection, image labels, English text reading, barcode (ML Kit), Arabic text reading (Tesseract), sound recognition (YAMNet). All work without internet.'), style: const TextStyle(fontSize: 18, height: 1.5)),
        const SizedBox(height: 14),
        Text(tr('نموذج ترجمة الأسماء للعربية: $state', 'Arabic translation model: $state'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        WideButton(icon: Icons.download_rounded, label: tr('تنزيل نموذج الترجمة للعربية (يحتاج إنترنت مرة واحدة)', 'Download the Arabic translation model (needs internet once)'), onTap: _download),
        const SizedBox(height: 10),
        WideButton(icon: Icons.delete_rounded, label: tr('حذف نموذج الترجمة', 'Delete the translation model'), onTap: _delete),
        const SizedBox(height: 10),
        WideButton(
            icon: Icons.record_voice_over_rounded,
            label: tr('إعدادات الصوت واللغات في أندرويد (حزم الصوت والتعرف على الكلام)', 'Android voice and language settings (speech voices and recognition packs)'),
            onTap: () async {
              try {
                await const AndroidIntent(action: 'com.android.settings.TTS_SETTINGS').launch();
              } catch (_) {
                Voice.i.speak(tr('تعذر فتح الإعدادات.', 'Could not open settings.'));
              }
            }),
        const SizedBox(height: 16),
        if (out.isNotEmpty) Semantics(liveRegion: true, child: Text(out, style: const TextStyle(fontSize: 20))),
        const SizedBox(height: 12),
        Text(tr('نماذج Whisper وPiper وVosk الكبيرة غير مضمنة: حجمها كبير وتحتاج جهازاً قوياً. نستخدم خدمة الكلام الموجودة في الهاتف.', 'Large Whisper, Piper and Vosk models are not included: they are big and need a strong phone. The app uses the speech service already on the phone.'), style: const TextStyle(fontSize: 15)),
      ]),
    );
  }
}
