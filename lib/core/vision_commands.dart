import '../screens/camera_screen.dart';
import '../screens/reading.dart';
import 'arabic.dart';
import 'commands.dart';
import 'settings.dart';

/// Voice commands for the camera and reading features.
void registerVisionCommands() {
  extraHandlers.addAll([
    (raw, n) async {
      final findKeys = ['فين ', 'اين ', 'دور علي', 'دوري علي', 'where is', 'where are', 'find my', 'find the', 'look for'];
      if (has(n, findKeys)) {
        final q = after(raw, n, findKeys).replaceAll(RegExp(r'^(ال)'), '').trim();
        await go(CameraScreen(start: VMode.find, query: q.isEmpty ? null : q));
        return '';
      }
      return null;
    },
    (raw, n) async {
      if (has(n, ['ما الموجود', 'ايه قدامي', 'ايه اللي قدامي', 'صف ما', 'وصف', 'what is in front', "what's in front", 'describe', 'what do you see', 'around me'])) {
        await go(const CameraScreen(start: VMode.describe));
        return '';
      }
      if (has(n, ['لون', 'colour', 'color'])) {
        await go(const CameraScreen(start: VMode.color));
        return '';
      }
      if (has(n, ['باركود', 'منتج', 'barcode', 'qr', 'product'])) {
        await go(const CameraScreen(start: VMode.product));
        return '';
      }
      if (has(n, ['عمله', 'فلوس', 'ورقه', 'جنيه', 'banknote', 'currency', 'money', 'bill'])) {
        await go(const CameraScreen(start: VMode.currency));
        return '';
      }
      if (has(n, ['دواء', 'علبه دوا', 'دوا', 'medicine', 'medication', 'pills'])) {
        await go(const CameraScreen(start: VMode.medicine));
        return '';
      }
      if (has(n, ['اقرا الورقه', 'اقرا النص', 'اقرا الصفحه', 'اقرا لي', 'read text', 'read this', 'read the page', 'read the text', 'ocr'])) {
        await go(const CameraScreen(start: VMode.text));
        return '';
      }
      if (has(n, ['الكاميرا', 'camera', 'صوره', 'photo'])) {
        await go(const CameraScreen());
        return tr('فتحت مساعد الكاميرا.', 'Opened the camera assistant.');
      }
      if (has(n, ['القراءه', 'كتاب', 'reading', 'book'])) {
        await go(const ReadingScreen());
        return tr('فتحت مركز القراءة.', 'Opened the reading centre.');
      }
      return null;
    },
  ]);
}

// keep import used
String _unused(String s) => normalize(s);
