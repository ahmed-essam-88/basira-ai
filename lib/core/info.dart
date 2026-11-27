import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'settings.dart';

/// Free public data: Open-Meteo weather, Aladhan prayer times, exchange rates.
class Info {
  static String weatherWord(int c) {
    final ar = Settings.i.ar;
    if (c == 0) return ar ? 'سماء صافية' : 'clear sky';
    if (c <= 2) return ar ? 'غائم جزئياً' : 'partly cloudy';
    if (c == 3) return ar ? 'غائم' : 'overcast';
    if (c == 45 || c == 48) return ar ? 'ضباب' : 'fog';
    if (c >= 51 && c <= 57) return ar ? 'رذاذ' : 'drizzle';
    if (c >= 61 && c <= 67) return ar ? 'مطر' : 'rain';
    if (c >= 71 && c <= 77) return ar ? 'ثلج' : 'snow';
    if (c >= 80 && c <= 82) return ar ? 'زخات مطر' : 'rain showers';
    if (c >= 95) return ar ? 'عاصفة رعدية' : 'thunderstorm';
    return ar ? 'طقس متغير' : 'changeable weather';
  }

  static Future<String?> weather(double lat, double lon) async {
    try {
      final r = await http.get(Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m&timezone=auto')).timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return null;
      final c = (jsonDecode(r.body) as Map<String, dynamic>)['current'] as Map<String, dynamic>;
      final t = (c['temperature_2m'] as num).round();
      final f = (c['apparent_temperature'] as num).round();
      final w = (c['wind_speed_10m'] as num).round();
      final code = (c['weather_code'] as num).toInt();
      return tr('الطقس الآن: ${weatherWord(code)}. الحرارة $t درجة، والإحساس بها $f. سرعة الرياح $w كيلومتر في الساعة.', 'Weather now: ${weatherWord(code)}. Temperature $t degrees, feels like $f. Wind $w kilometers per hour.');
    } catch (_) {
      return null;
    }
  }

  /// Returns prayer map name -> HH:mm, plus hijri date string.
  static Future<Map<String, String>?> prayers(double lat, double lon) async {
    try {
      final d = DateFormat('dd-MM-yyyy').format(DateTime.now());
      final r = await http.get(Uri.parse('https://api.aladhan.com/v1/timings/$d?latitude=$lat&longitude=$lon&method=5')).timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return null;
      final data = (jsonDecode(r.body) as Map<String, dynamic>)['data'] as Map<String, dynamic>;
      final t = data['timings'] as Map<String, dynamic>;
      final h = (data['date'] as Map<String, dynamic>)['hijri'] as Map<String, dynamic>;
      return {
        'Fajr': t['Fajr'].toString().split(' ').first,
        'Sunrise': t['Sunrise'].toString().split(' ').first,
        'Dhuhr': t['Dhuhr'].toString().split(' ').first,
        'Asr': t['Asr'].toString().split(' ').first,
        'Maghrib': t['Maghrib'].toString().split(' ').first,
        'Isha': t['Isha'].toString().split(' ').first,
        'hijri': '${h['day']} ${(h['month'] as Map<String, dynamic>)[Settings.i.ar ? 'ar' : 'en']} ${h['year']}',
      };
    } catch (_) {
      return null;
    }
  }

  static String prayerSentence(Map<String, String> p) {
    final ar = Settings.i.ar;
    final names = ar ? {'Fajr': 'الفجر', 'Sunrise': 'الشروق', 'Dhuhr': 'الظهر', 'Asr': 'العصر', 'Maghrib': 'المغرب', 'Isha': 'العشاء'} : {'Fajr': 'Fajr', 'Sunrise': 'Sunrise', 'Dhuhr': 'Dhuhr', 'Asr': 'Asr', 'Maghrib': 'Maghrib', 'Isha': 'Isha'};
    final now = DateTime.now();
    String? next;
    for (final k in ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
      final hm = p[k]!.split(':');
      final dt = DateTime(now.year, now.month, now.day, int.parse(hm[0]), int.parse(hm[1]));
      if (dt.isAfter(now) && next == null) next = k;
    }
    final list = names.entries.map((e) => '${e.value} ${p[e.key]}').join('، ');
    return '${tr('مواقيت الصلاة اليوم', 'Prayer times today')} (${tr('الهيئة المصرية العامة للمساحة', 'Egyptian General Authority of Survey')}): $list. ${next == null ? '' : tr('الصلاة القادمة: ${names[next]} ${p[next]}.', 'Next: ${names[next]} at ${p[next]}.')} ${tr('التاريخ الهجري', 'Hijri date')}: ${p['hijri']}.';
  }

  static Future<Map<String, double>?> rates() async {
    try {
      final r = await http.get(Uri.parse('https://open.er-api.com/v6/latest/USD')).timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return null;
      final m = (jsonDecode(r.body) as Map<String, dynamic>)['rates'] as Map<String, dynamic>;
      return m.map((k, v) => MapEntry(k, (v as num).toDouble()));
    } catch (_) {
      return null;
    }
  }
}
