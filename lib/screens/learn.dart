import 'dart:math';
import 'package:flutter/material.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';

/// English (grade 1) Braille: letter -> dot numbers.
const brailleDots = <String, String>{
  'a': '1', 'b': '1 2', 'c': '1 4', 'd': '1 4 5', 'e': '1 5', 'f': '1 2 4', 'g': '1 2 4 5', 'h': '1 2 5', 'i': '2 4', 'j': '2 4 5',
  'k': '1 3', 'l': '1 2 3', 'm': '1 3 4', 'n': '1 3 4 5', 'o': '1 3 5', 'p': '1 2 3 4', 'q': '1 2 3 4 5', 'r': '1 2 3 5', 's': '2 3 4',
  't': '2 3 4 5', 'u': '1 3 6', 'v': '1 2 3 6', 'w': '2 4 5 6', 'x': '1 3 4 6', 'y': '1 3 4 5 6', 'z': '1 3 5 6',
};

/// Arabic Braille (unified), letters from https://en.wikipedia.org/wiki/Arabic_Braille
const arabicBrailleChars = <String, String>{
  'ا': '⠁', 'ب': '⠃', 'ت': '⠞', 'ث': '⠹', 'ج': '⠚', 'ح': '⠱', 'خ': '⠭', 'د': '⠙', 'ذ': '⠮', 'ر': '⠗',
  'ز': '⠵', 'س': '⠎', 'ش': '⠩', 'ص': '⠯', 'ض': '⠫', 'ط': '⠾', 'ظ': '⠿', 'ع': '⠷', 'غ': '⠣', 'ف': '⠋',
  'ق': '⠟', 'ك': '⠅', 'ل': '⠇', 'م': '⠍', 'ن': '⠝', 'ه': '⠓', 'و': '⠺', 'ي': '⠊', 'ى': '⠕', 'ة': '⠡',
};

/// Dot numbers (1..6) of a Unicode Braille pattern character.
String dotsOf(String ch) {
  final v = ch.codeUnitAt(0) - 0x2800;
  final d = <int>[];
  for (var i = 0; i < 6; i++) {
    if (v & (1 << i) != 0) d.add(i + 1);
  }
  return d.join(' ');
}

class Lesson {
  const Lesson(this.titleAr, this.titleEn, this.ar, this.en);
  final String titleAr, titleEn, ar, en;
}

const lessons = <Lesson>[
  Lesson(
    'خلية برايل',
    'The Braille cell',
    'خلية برايل ست نقاط في عمودين. العمود الأيسر من أعلى لأسفل نقاط واحد واثنين وثلاثة. والعمود الأيمن نقاط أربعة وخمسة وستة. كل حرف هو توليفة من هذه النقاط.',
    'A Braille cell has six dots in two columns. The left column from top to bottom is dots one, two and three. The right column is dots four, five and six. Every letter is a pattern of these dots.',
  ),
  Lesson(
    'الأرقام في برايل',
    'Numbers in Braille',
    'الأرقام من واحد إلى تسعة والصفر تُكتب بنفس أشكال الحروف من إيه إلى جيه، بعد علامة الرقم وهي النقاط ثلاثة وأربعة وخمسة وستة.',
    'The digits one to nine and zero use the same patterns as the letters a to j, after the number sign, which is dots three, four, five and six.',
  ),
  Lesson(
    'إيماءات قارئ الشاشة (TalkBack)',
    'Screen reader gestures (TalkBack)',
    'اسحب لليمين للعنصر التالي، ولليسار للعنصر السابق. اضغط مرتين للتفعيل. المس واسحب لاستكشاف الشاشة. اسحب بإصبعين لأعلى أو لأسفل للتمرير. اضغط بإصبعين لإيقاف أو استئناف الكلام. هذه الإيماءات تخص نظام أندرويد وقد تختلف قليلاً حسب الجهاز.',
    'Swipe right for the next item and left for the previous one. Double tap to activate. Touch and drag to explore the screen. Swipe up or down with two fingers to scroll. Tap with two fingers to pause or resume speech. These gestures belong to Android and may differ slightly by device.',
  ),
  Lesson(
    'استخدام بصيرة بالصوت',
    'Using Basira by voice',
    'اضغط زر الميكروفون الكبير في الصفحة الرئيسية وقل أمراً. أمثلة: كم الساعة. الطقس. أقرب صيدلية. وصلني لـ وجهة. افتح واتساب. اقرأ الإشعارات. اقرأ الشاشة. نكتة. قل كرر لإعادة آخر جملة.',
    'Press the big microphone on the home screen and say a command. Examples: what time is it. Weather. Nearest pharmacy. Take me to a place. Open WhatsApp. Read notifications. Read the screen. Tell me a joke. Say repeat to hear the last sentence again.',
  ),
];

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('التعلم', 'Learning'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        WideButton(icon: Icons.grid_view_rounded, label: tr('مدرب برايل الإنجليزي', 'English Braille trainer'), onTap: () => go2(context, const BrailleTrainer())),
        const SizedBox(height: 10),
        WideButton(icon: Icons.translate_rounded, label: tr('مدرب برايل العربي', 'Arabic Braille trainer'), onTap: () => go2(context, const BrailleTrainer(arabic: true))),
        const SizedBox(height: 10),
        for (final l in lessons) ...[
          WideButton(
              icon: Icons.menu_book_rounded,
              label: tr(l.titleAr, l.titleEn),
              onTap: () {
                Voice.i.speak(tr(l.ar, l.en));
              }),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        Text(tr('المضاف: حروف برايل العربي الموحد وبرايل الإنجليزي (المستوى الأول). الاختصارات والتشكيل غير مضافة. المصدر: ويكيبيديا، برايل العربي.', 'Included: unified Arabic Braille letters and English grade 1 Braille. Contractions and vowel marks are not included. Source: Wikipedia, Arabic Braille.'), style: const TextStyle(fontSize: 15)),
      ]),
    );
  }
}

void go2(BuildContext c, Widget w) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));

class BrailleTrainer extends StatefulWidget {
  const BrailleTrainer({super.key, this.arabic = false});
  final bool arabic;
  @override
  State<BrailleTrainer> createState() => _BrailleTrainerState();
}

class _BrailleTrainerState extends State<BrailleTrainer> {
  late String letter = widget.arabic ? 'ا' : 'a';
  String dots(String l) => widget.arabic ? dotsOf(arabicBrailleChars[l]!) : brailleDots[l]!;
  bool showDots = false;
  final r = Random();

  void _next() {
    final keys = (widget.arabic ? arabicBrailleChars.keys : brailleDots.keys).toList();
    setState(() {
      letter = keys[r.nextInt(keys.length)];
      showDots = false;
    });
    Voice.i.speak(tr('الحرف $letter. حاول تتذكر نقاطه ثم اضغط اكشف النقاط.', 'Letter $letter. Try to recall its dots, then press reveal.'));
  }

  void _reveal() {
    setState(() => showDots = true);
    Voice.i.speak(tr('الحرف $letter نقاطه: ${dots(letter)}', 'Letter $letter has dots: ${dots(letter)}'));
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('مدرب برايل', 'Braille trainer'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Semantics(liveRegion: true, child: Text(showDots ? '${letter.toUpperCase()}: ${dots(letter)}' : letter.toUpperCase(), style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w800), textAlign: TextAlign.center)),
        const SizedBox(height: 16),
        WideButton(icon: Icons.skip_next_rounded, label: tr('حرف جديد', 'New letter'), onTap: _next),
        const SizedBox(height: 10),
        WideButton(icon: Icons.visibility_rounded, label: tr('اكشف النقاط', 'Reveal dots'), onTap: _reveal),
        const SizedBox(height: 10),
        WideButton(icon: Icons.list_rounded, label: tr('اقرأ الأبجدية كاملة', 'Read the whole alphabet'), onTap: () {
          Voice.i.speak((widget.arabic ? arabicBrailleChars.keys : brailleDots.keys).map((k) => '$k: ${dots(k)}').join('. '));
        }),
      ]),
    );
  }
}
