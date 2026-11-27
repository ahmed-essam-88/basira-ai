import 'package:flutter/material.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart' show BarcodeType;
import '../core/db.dart';
import '../core/settings.dart';
import '../core/vision.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';

enum VMode { describe, find, text, color, product, currency, medicine, label }

/// Camera assistant: take a photo, analyse it on the phone, speak the answer.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key, this.start, this.query});
  final VMode? start;
  final String? query;
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  String result = '';
  bool busy = false;
  VMode? last;
  final findCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.query != null) findCtl.text = widget.query!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.start != null) {
        _run(widget.start!);
      } else {
        Voice.i.speak(tr('مساعد الكاميرا. اختر ما تريد، ثم صوّر.', 'Camera assistant. Choose what you want, then take a photo.'));
      }
    });
  }

  Future<void> _say(String t) async {
    if (mounted) setState(() => result = t);
    await Voice.i.speak(t);
  }

  Future<void> _run(VMode m, {bool gallery = false}) async {
    if (busy) return;
    if (m == VMode.find && findCtl.text.trim().isEmpty) {
      final t = await Voice.i.listenOnce();
      if (t == null) {
        await _say(tr('قل اسم الشيء الذي تبحث عنه.', 'Say the name of the thing you are looking for.'));
        return;
      }
      findCtl.text = t.replaceAll(RegExp(r'^(فين|أين|دور على|دوري على|where is|find)\s*', caseSensitive: false), '');
    }
    last = m;
    setState(() => busy = true);
    await Voice.i.speak(tr('وجّه الكاميرا وصوّر.', 'Point the camera and take the photo.'), remember: false);
    final path = await Vision.i.capture(gallery: gallery);
    if (path == null) {
      if (mounted) setState(() => busy = false);
      await _say(tr('لم يتم التقاط صورة. تأكد من إذن الكاميرا.', 'No photo taken. Check the camera permission.'));
      return;
    }
    await Voice.i.speak(tr('جاري التحليل', 'Analysing'), remember: false);
    String out;
    try {
      switch (m) {
        case VMode.describe:
          out = await Vision.i.describe(path);
        case VMode.find:
          out = await Vision.i.find(path, findCtl.text.trim());
        case VMode.color:
          final c = await Vision.i.dominantColor(path);
          out = tr('اللون في منتصف الصورة: $c', 'The colour in the middle of the picture: $c');
        case VMode.text:
        case VMode.label:
          final t = await Vision.i.readText(path);
          if (t.isEmpty) {
            out = tr('لم أجد نصاً مقروءاً. ملحوظة: قراءة النص العربي غير متاحة بعد، والإنجليزي والأرقام تعمل.', 'No readable text found. Note: Arabic text recognition is not available yet; English and digits work.');
          } else {
            final exp = Vision.i.expiryDates(t);
            out = t + (m == VMode.label && exp.isNotEmpty ? '\n${tr('تواريخ محتملة', 'Possible dates')}: ${exp.join(', ')}' : '');
          }
        case VMode.currency:
          final t = await Vision.i.readText(path);
          out = Vision.i.currencyGuess(t);
        case VMode.product:
          final codes = await Vision.i.barcodes(path);
          if (codes.isEmpty) {
            out = tr('لم أجد باركود أو QR. قرّب الكاميرا وثبّتها.', 'No barcode or QR found. Move closer and hold steady.');
          } else {
            final b = codes.first;
            final raw = b.rawValue ?? '';
            final info = (b.type == BarcodeType.url || b.type == BarcodeType.text || raw.length < 6) ? null : await Vision.i.product(raw);
            out = info != null ? info : '${tr('محتوى الباركود', 'Barcode content')}: $raw';
          }
        case VMode.medicine:
          final t = await Vision.i.readText(path);
          final exp = Vision.i.expiryDates(t);
          out = (t.isEmpty ? tr('لم أستطع قراءة العبوة.', 'I could not read the package.') : t) +
              (exp.isNotEmpty ? '\n${tr('تواريخ ظهرت على العبوة', 'Dates seen on the package')}: ${exp.join(', ')}' : '') +
              '\n${tr('تحقق دائماً من اسم الدواء والجرعة وتاريخ الانتهاء مع صيدلي أو طبيب. لا أصف أدوية ولا أحسب جرعات.', 'Always verify the medicine name, dose and expiry with a pharmacist or doctor. I do not prescribe or calculate doses.')}';
      }
    } catch (e) {
      out = tr('حدث خطأ أثناء التحليل. حاول مرة أخرى.', 'An error happened while analysing. Try again.');
    }
    if (mounted) setState(() => busy = false);
    await _say(out);
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('مساعد الكاميرا', 'Camera assistant'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        if (busy) const LinearProgressIndicator(),
        WideButton(icon: Icons.visibility_rounded, label: tr('ما الموجود أمامي؟', 'What is in front of me?'), hint: tr('يصف الأجسام ومكانها', 'Describes objects and where they are'), onTap: () => _run(VMode.describe)),
        const SizedBox(height: 10),
        TextField(controller: findCtl, style: const TextStyle(fontSize: 18), decoration: InputDecoration(labelText: tr('ابحث عن شيء (مثلاً: مفاتيح، كوب)', 'Find an object (e.g. keys, cup)'))),
        const SizedBox(height: 8),
        WideButton(icon: Icons.search_rounded, label: tr('دوّر على الشيء', 'Find the object'), onTap: () => _run(VMode.find)),
        const SizedBox(height: 10),
        WideButton(icon: Icons.text_fields_rounded, label: tr('اقرأ النص', 'Read text'), onTap: () => _run(VMode.text)),
        const SizedBox(height: 10),
        WideButton(icon: Icons.photo_library_rounded, label: tr('اقرأ نصاً من صورة في المعرض', 'Read text from a gallery photo'), onTap: () => _run(VMode.text, gallery: true)),
        const SizedBox(height: 10),
        WideButton(icon: Icons.palette_rounded, label: tr('ما هذا اللون؟', 'What colour is this?'), onTap: () => _run(VMode.color)),
        const SizedBox(height: 10),
        WideButton(icon: Icons.qr_code_scanner_rounded, label: tr('باركود / QR / منتج', 'Barcode / QR / product'), hint: tr('يقرأ الباركود ويبحث عن المنتج في قاعدة بيانات مفتوحة', 'Reads the barcode and looks the product up in an open database'), onTap: () => _run(VMode.product)),
        const SizedBox(height: 10),
        WideButton(icon: Icons.payments_rounded, label: tr('العملة (تخمين فقط)', 'Banknote (guess only)'), onTap: () => _run(VMode.currency)),
        const SizedBox(height: 10),
        WideButton(icon: Icons.sell_rounded, label: tr('ملصق منتج: سعر وانتهاء ومكونات', 'Product label: price, expiry, ingredients'), onTap: () => _run(VMode.label)),
        const SizedBox(height: 10),
        WideButton(icon: Icons.medication_rounded, label: tr('علبة دواء', 'Medicine box'), onTap: () => _run(VMode.medicine)),
        const SizedBox(height: 18),
        if (result.isNotEmpty) ...[
          Semantics(liveRegion: true, child: Card(child: Padding(padding: const EdgeInsets.all(14), child: SelectableText(result, style: const TextStyle(fontSize: 19, height: 1.6))))),
          const SizedBox(height: 10),
          WideButton(icon: Icons.replay_rounded, label: tr('كرر الإجابة', 'Repeat answer'), onTap: () => Voice.i.speak(result)),
          const SizedBox(height: 10),
          WideButton(icon: Icons.save_alt_rounded, label: tr('احفظ كملاحظة', 'Save as note'), onTap: () async {
            await Db.i.add(Item(kind: 'note', a: result.split('\n').first.length > 40 ? result.substring(0, 40) : result.split('\n').first, b: result));
            if (mounted) toast(context, tr('تم الحفظ', 'Saved'));
            Voice.i.speak(tr('تم الحفظ في الملاحظات', 'Saved to notes'));
          }),
          if (last == VMode.medicine) ...[
            const SizedBox(height: 10),
            WideButton(icon: Icons.add_circle_rounded, label: tr('أضف إلى قائمة أدويتي', 'Add to my medicines'), onTap: () async {
              await Db.i.add(Item(kind: 'med', a: result.split('\n').first, b: ''));
              Voice.i.speak(tr('تمت الإضافة', 'Added'));
            }),
          ],
        ],
        const SizedBox(height: 18),
        Text(tr('التحليل على الهاتف (Google ML Kit). النتائج تقديرية وليست مضمونة. لا تعتمد عليها وحدها في الأمان أو الدواء أو المال.', 'Analysis runs on the phone (Google ML Kit). Results are estimates, not guaranteed. Do not rely on them alone for safety, medicine or money.'), style: const TextStyle(fontSize: 14)),
      ]),
    );
  }
}
