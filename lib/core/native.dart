import 'package:flutter/services.dart';

/// Bridge to the Kotlin notification listener and accessibility service.
/// Both services are off until the user switches them on in Android settings.
class Native {
  static const _c = MethodChannel('basira/native');

  static Future<T?> _call<T>(String m, [Map<String, dynamic>? a]) async {
    try {
      return await _c.invokeMethod<T>(m, a);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> accEnabled() async => (await _call<bool>('accEnabled')) ?? false;
  static Future<bool> notifEnabled() async => (await _call<bool>('notifEnabled')) ?? false;
  static Future<List<String>> notifications() async {
    final r = await _call<List<dynamic>>('notifications');
    return (r ?? []).map((e) => e.toString()).toList();
  }

  static Future<String?> screenText() => _call<String>('screenText');
  static Future<bool> clickText(String t) async => (await _call<bool>('clickText', {'text': t})) ?? false;
  static Future<bool> global(String kind) async => (await _call<bool>('global', {'kind': kind})) ?? false;
  static Future<bool> scroll(bool forward) async => (await _call<bool>('scroll', {'forward': forward})) ?? false;
  static Future<void> openAccSettings() => _call<bool>('openAccSettings');
  static Future<void> openNotifSettings() => _call<bool>('openNotifSettings');
}

/// Sound awareness bridge (YAMNet on device).
class SoundNative {
  static const _c = MethodChannel('basira/native');
  static Future<bool> start() async {
    try {
      return (await _c.invokeMethod<bool>('soundStart')) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stop() async {
    try {
      await _c.invokeMethod<bool>('soundStop');
    } catch (_) {}
  }

  /// "Label:percent;Label:percent" for the last second, empty when quiet.
  static Future<String> last() async {
    try {
      return (await _c.invokeMethod<String>('soundLast')) ?? '';
    } catch (_) {
      return '';
    }
  }
}
