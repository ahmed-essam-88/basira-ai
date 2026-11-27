import 'package:android_intent_plus/android_intent.dart';
import 'package:torch_light/torch_light.dart';
import 'package:url_launcher/url_launcher.dart';
import 'settings.dart';

/// Phone control through official Android intents. The system always shows the final screen,
/// so the user confirms every call, message or alarm.
class Phone {
  static bool torchOn = false;

  static Future<String> torch(bool on) async {
    try {
      if (on) {
        await TorchLight.enableTorch();
      } else {
        await TorchLight.disableTorch();
      }
      torchOn = on;
      return on ? tr('شغلت الكشاف.', 'Flashlight on.') : tr('أطفأت الكشاف.', 'Flashlight off.');
    } catch (_) {
      return tr('الكشاف غير متاح أو الكاميرا مستخدمة الآن.', 'Flashlight is not available or the camera is in use.');
    }
  }

  static Future<bool> settings(String action) async {
    try {
      await AndroidIntent(action: action).launch();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> alarm(int h, int m, String msg) async {
    try {
      await AndroidIntent(action: 'android.intent.action.SET_ALARM', arguments: {
        'android.intent.extra.alarm.HOUR': h,
        'android.intent.extra.alarm.MINUTES': m,
        'android.intent.extra.alarm.MESSAGE': msg,
        'android.intent.extra.alarm.SKIP_UI': false,
      }).launch();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> timer(int seconds, String msg) async {
    try {
      await AndroidIntent(action: 'android.intent.action.SET_TIMER', arguments: {
        'android.intent.extra.alarm.LENGTH': seconds,
        'android.intent.extra.alarm.MESSAGE': msg,
        'android.intent.extra.alarm.SKIP_UI': false,
      }).launch();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> webSearch(String q) async {
    try {
      return await launchUrl(Uri.parse('https://duckduckgo.com/?q=${Uri.encodeQueryComponent(q)}'), mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> systemCamera() async {
    try {
      await AndroidIntent(action: 'android.media.action.IMAGE_CAPTURE').launch();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> whatsapp() async {
    try {
      return await launchUrl(Uri.parse('whatsapp://send'), mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Parses "7", "7:30", "7 30", with am/pm or صباحا/مساء. Returns [h, m] or null.
  static List<int>? parseTime(String n) {
    final m = RegExp(r'(\d{1,2})(?:[:\s](\d{2}))?').firstMatch(n);
    if (m == null) return null;
    var h = int.parse(m.group(1)!);
    final min = m.group(2) == null ? 0 : int.parse(m.group(2)!);
    final pm = RegExp(r'مساء|عصرا|بعد الظهر|pm|p m|ليلا').hasMatch(n);
    final am = RegExp(r'صباح|am|a m|فجر').hasMatch(n);
    if (pm && h < 12) h += 12;
    if (am && h == 12) h = 0;
    if (h > 23 || min > 59) return null;
    if (n.contains('ونص') || n.contains('half past')) return [h, 30];
    if (n.contains('وربع') || n.contains('quarter past')) return [h, 15];
    return [h, min];
  }

  static int? parseTimerSeconds(String n) {
    final m = RegExp(r'(\d+)\s*(ساعه|ساعات|hour|hours|دقيقه|دقايق|دقائق|minute|minutes|min|ثانيه|ثواني|second|seconds|sec)').firstMatch(n);
    if (m == null) return null;
    final v = int.parse(m.group(1)!);
    final u = m.group(2)!;
    if (u.startsWith('ساع') || u.startsWith('hour')) return v * 3600;
    if (u.startsWith('دق') || u.startsWith('min')) return v * 60;
    return v;
  }
}
