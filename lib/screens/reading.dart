import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/commands.dart';
import '../core/db.dart';
import '../core/files.dart';
import '../core/settings.dart';
import '../core/vision.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';

/// Reading centre: OCR from camera or gallery, pasted text, history, paragraph reader.
class ReadingScreen extends StatefulWidget {
  const ReadingScreen({super.key});
  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  List<Item> history = [];
  final ctl = TextEditingController();
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await Db.i.list('history');
    if (mounted) setState(() => history = l);
  }

  Future<void> _open(String title, String text) async {
    if (text.trim().isEmpty) return;
    final id = await Db.i.add(Item(kind: 'history', a: title, b: text));
    await go(ReaderScreen(id: id, title: title, text: text));
    _load();
  }

  Future<void> _ocr({bool gallery = false}) async {
    if (busy) return;
    setState(() => busy = true);
    await Voice.i.speak(tr('صوّر الصفحة.', 'Take a photo of the page.'), remember: false);
    final path = await Vision.i.capture(gallery: gallery);
    if (path == null) {
      if (mounted) setState(() => busy = false);
      Voice.i.speak(tr('لم يتم التقاط صورة.', 'No photo taken.'));
      return;
    }
    final t = await Vision.i.readText(path);
    if (mounted) setState(() => busy = false);
    if (t.isEmpty) {
      Voice.i.speak(tr('لم أجد نصاً. القراءة تدعم الإنجليزي والأرقام الآن، والعربي غير متاح بعد.', 'No text found. Reading supports English and digits now; Arabic is not available yet.'));
      return;
    }
    await _open(t.split('\n').first.trim().length > 30 ? t.substring(0, 30) : t.split('\n').first.trim(), t);
  }

  Future<void> _arabic() async {
    if (busy) return;
    setState(() => busy = true);
    await Voice.i.speak(tr('صوّر الصفحة العربية.', 'Photograph the Arabic page.'), remember: false);
    final path = await Vision.i.capture();
    if (path == null) {
      if (mounted) setState(() => busy = false);
      Voice.i.speak(tr('لم يتم التقاط صورة.', 'No photo taken.'));
      return;
    }
    final t = await Files.arabicOcr(path);
    if (mounted) setState(() => busy = false);
    if (t.isEmpty) {
      Voice.i.speak(tr('لم أتعرف على نص عربي. جرب إضاءة أفضل وصفحة مستقيمة.', 'No Arabic text recognised. Try better light and a straight page.'));
      return;
    }
    await _open(tr('نص عربي', 'Arabic text'), t);
  }

  Future<void> _file() async {
    if (busy) return;
    setState(() => busy = true);
    final r = await Files.pickAndRead();
    if (mounted) setState(() => busy = false);
    if (r == null) return;
    if (r.$2.trim().isEmpty) {
      Voice.i.speak(r.$1);
      return;
    }
    await _open(r.$1, r.$2);
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('مركز القراءة', 'Reading centre'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        if (busy) const LinearProgressIndicator(),
        WideButton(icon: Icons.photo_camera_rounded, label: tr('اقرأ صفحة بالكاميرا', 'Read a page with the camera'), onTap: _ocr),
        const SizedBox(height: 10),
        WideButton(icon: Icons.photo_library_rounded, label: tr('اقرأ من صورة في المعرض', 'Read from a gallery photo'), onTap: () => _ocr(gallery: true)),
        const SizedBox(height: 10),
        WideButton(icon: Icons.translate_rounded, label: tr('اقرأ صفحة عربية بالكاميرا (تجريبي)', 'Read an Arabic page with the camera (experimental)'), onTap: _arabic),
        const SizedBox(height: 10),
        WideButton(icon: Icons.description_rounded, label: tr('افتح ملف TXT أو EPUB أو PDF أو DOCX', 'Open a TXT, EPUB, PDF or DOCX file'), onTap: _file),
        const SizedBox(height: 14),
        TextField(controller: ctl, minLines: 3, maxLines: 8, style: const TextStyle(fontSize: 18), decoration: InputDecoration(labelText: tr('الصق أو اكتب نصاً للقراءة', 'Paste or type text to read'))),
        const SizedBox(height: 8),
        WideButton(icon: Icons.record_voice_over_rounded, label: tr('اقرأ هذا النص', 'Read this text'), onTap: () => _open(tr('نص مكتوب', 'Typed text'), ctl.text)),
        const SizedBox(height: 18),
        Semantics(header: true, child: Text(tr('سجل القراءة', 'Reading history'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
        if (history.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(tr('لا يوجد بعد.', 'Nothing yet.'), style: const TextStyle(fontSize: 18))),
        for (final h in history)
          ListTile(
            minTileHeight: 64,
            title: Text(h.a, style: const TextStyle(fontSize: 18)),
            subtitle: Text(DateTime.fromMillisecondsSinceEpoch(h.ts).toString().substring(0, 16)),
            trailing: IconButton(tooltip: tr('حذف', 'Delete'), icon: const Icon(Icons.delete), onPressed: () async {
              await Db.i.remove(h.id!);
              _load();
            }),
            onTap: () async {
              await go(ReaderScreen(id: h.id!, title: h.a, text: h.b));
            },
          ),
      ]),
    );
  }
}

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.id, required this.title, required this.text});
  final int id;
  final String title;
  final String text;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late List<String> paras;
  int idx = 0;
  bool playing = false;

  @override
  void initState() {
    super.initState();
    paras = widget.text.split(RegExp(r'\n\s*\n|\n')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (paras.isEmpty) paras = [widget.text];
    _restore();
  }

  Future<void> _restore() async {
    final p = await SharedPreferences.getInstance();
    final v = p.getInt('pos_${widget.id}') ?? 0;
    if (mounted) setState(() => idx = v.clamp(0, paras.length - 1));
    Voice.i.speak(tr('فتحت ${widget.title}. ${paras.length} فقرة. اضغط تشغيل.', 'Opened ${widget.title}. ${paras.length} paragraphs. Press play.'));
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('pos_${widget.id}', idx);
  }

  Future<void> _play() async {
    if (playing) return;
    setState(() => playing = true);
    while (playing && idx < paras.length && mounted) {
      await Voice.i.speak(paras[idx], remember: false);
      if (!playing || !mounted) break;
      if (idx < paras.length - 1) {
        setState(() => idx++);
        await _save();
      } else {
        break;
      }
    }
    if (mounted) setState(() => playing = false);
  }

  Future<void> _stop() async {
    playing = false;
    await Voice.i.stop();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    playing = false;
    Voice.i.stop();
    super.dispose();
  }

  Future<void> _jump(int d) async {
    final was = playing;
    await _stop();
    setState(() => idx = (idx + d).clamp(0, paras.length - 1));
    await _save();
    if (was) {
      _play();
    } else {
      Voice.i.speak(paras[idx], remember: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: widget.title,
      child: Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Semantics(liveRegion: true, label: '${tr('فقرة', 'Paragraph')} ${idx + 1} ${tr('من', 'of')} ${paras.length}. ${paras[idx]}', child: Text('${idx + 1}/${paras.length}\n\n${paras[idx]}', style: const TextStyle(fontSize: 24, height: 1.7))),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Row(children: [
              Expanded(child: WideButton(icon: Icons.skip_previous_rounded, label: tr('السابق', 'Previous'), onTap: () => _jump(-1))),
              const SizedBox(width: 8),
              Expanded(child: WideButton(icon: Icons.skip_next_rounded, label: tr('التالي', 'Next'), onTap: () => _jump(1))),
            ]),
            const SizedBox(height: 8),
            WideButton(icon: playing ? Icons.stop_rounded : Icons.play_arrow_rounded, label: playing ? tr('إيقاف', 'Stop') : tr('تشغيل القراءة', 'Play'), onTap: playing ? _stop : _play),
          ]),
        ),
      ]),
    );
  }
}
