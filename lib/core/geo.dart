import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'settings.dart';

const _ua = {'User-Agent': 'BasiraAI/0.1 (accessibility app; github.com/ahmed-essam-88/basira-ai)'};

class Place {
  Place(this.name, this.lat, this.lon, [this.dist = 0]);
  final String name;
  final double lat, lon;
  double dist;
}

class RouteStep {
  RouteStep(this.text, this.lat, this.lon, this.meters);
  final String text;
  final double lat, lon, meters;
}

class Geo {
  /// Route polyline from the last routing call, as [lat, lon] pairs. Used for off-route detection.
  static List<List<double>> routeLine = [];

  /// Distance in meters from a point to the stored route line (equirectangular approximation).
  static double distToLine(double lat, double lon) {
    if (routeLine.length < 2) return 0;
    final kx = math.cos(rad(lat)) * 111320.0;
    const ky = 110540.0;
    var best = double.infinity;
    for (var i = 0; i + 1 < routeLine.length; i++) {
      final ax = (routeLine[i][1] - lon) * kx, ay = (routeLine[i][0] - lat) * ky;
      final bx = (routeLine[i + 1][1] - lon) * kx, by = (routeLine[i + 1][0] - lat) * ky;
      final dx = bx - ax, dy = by - ay;
      final l2 = dx * dx + dy * dy;
      var t = l2 == 0 ? 0.0 : (-(ax * dx + ay * dy) / l2);
      t = t.clamp(0.0, 1.0);
      final px = ax + t * dx, py = ay + t * dy;
      final d = math.sqrt(px * px + py * py);
      if (d < best) best = d;
    }
    return best;
  }

  /// Current GPS fix, or null with a spoken-friendly reason in [lastError].
  static String lastError = '';
  static Future<Position?> here() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        lastError = tr('خدمة الموقع مغلقة. شغّل الموقع من الإعدادات.', 'Location is turned off. Turn it on in settings.');
        return null;
      }
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
        lastError = tr('لا يوجد إذن للموقع.', 'No location permission.');
        return null;
      }
      return await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)));
    } catch (_) {
      lastError = tr('لم أستطع تحديد موقعك. اخرج لمكان مفتوح وحاول مرة أخرى.', 'I could not get your location. Move to an open area and try again.');
      return null;
    }
  }

  static double dist(double a, double b, double c, double d) => Geolocator.distanceBetween(a, b, c, d);
  static double bearing(double a, double b, double c, double d) => (Geolocator.bearingBetween(a, b, c, d) + 360) % 360;

  /// "on your right / ahead..." from a bearing and the phone heading.
  static String relative(double bearingTo, double? heading) {
    final ar = Settings.i.ar;
    if (heading == null) return ar ? 'باتجاه ${compass(bearingTo)}' : 'towards ${compass(bearingTo)}';
    var d = (bearingTo - heading + 540) % 360 - 180; // -180..180
    final a = d.abs();
    if (a < 25) return ar ? 'أمامك' : 'ahead of you';
    if (a > 155) return ar ? 'خلفك' : 'behind you';
    if (d > 0) return a < 70 ? (ar ? 'أمامك على اليمين' : 'ahead on your right') : (ar ? 'على يمينك' : 'on your right');
    return a < 70 ? (ar ? 'أمامك على اليسار' : 'ahead on your left') : (ar ? 'على يسارك' : 'on your left');
  }

  static String compass(double b) {
    final ar = Settings.i.ar;
    final n = ar ? ['الشمال', 'الشمال الشرقي', 'الشرق', 'الجنوب الشرقي', 'الجنوب', 'الجنوب الغربي', 'الغرب', 'الشمال الغربي'] : ['north', 'north-east', 'east', 'south-east', 'south', 'south-west', 'west', 'north-west'];
    return n[((b + 22.5) % 360 ~/ 45)];
  }

  static String meters(double m) {
    final ar = Settings.i.ar;
    if (m >= 1000) return ar ? '${(m / 1000).toStringAsFixed(1)} كيلومتر' : '${(m / 1000).toStringAsFixed(1)} kilometers';
    return ar ? '${(m / 10).round() * 10} متر' : '${(m / 10).round() * 10} meters';
  }

  /// Reverse geocoding (OpenStreetMap Nominatim, free; fair-use 1 request/second).
  static Future<String?> address(double lat, double lon) async {
    try {
      final r = await http.get(Uri.parse('https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=18&accept-language=${Settings.i.ar ? 'ar' : 'en'}&lat=$lat&lon=$lon'), headers: _ua).timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return null;
      final m = jsonDecode(r.body) as Map<String, dynamic>;
      return m['display_name']?.toString();
    } catch (_) {
      return null;
    }
  }

  static Future<Place?> search(String q, double lat, double lon) async {
    try {
      final r = await http.get(Uri.parse('https://nominatim.openstreetmap.org/search?format=jsonv2&limit=1&accept-language=${Settings.i.ar ? 'ar' : 'en'}&q=${Uri.encodeQueryComponent(q)}&viewbox=${lon - 0.3},${lat + 0.3},${lon + 0.3},${lat - 0.3}'), headers: _ua).timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return null;
      final l = jsonDecode(r.body) as List;
      if (l.isEmpty) return null;
      final m = l.first as Map<String, dynamic>;
      return Place(m['display_name'].toString().split(',').first, double.parse(m['lat'].toString()), double.parse(m['lon'].toString()));
    } catch (_) {
      return null;
    }
  }

  /// Nearby places from OpenStreetMap via Overpass (free). [tag] like amenity=pharmacy.
  static Future<List<Place>> nearby(String tag, double lat, double lon, {int radius = 2000}) async {
    final kv = tag.split('=');
    final q = '[out:json][timeout:20];(node["${kv[0]}"="${kv[1]}"](around:$radius,$lat,$lon);way["${kv[0]}"="${kv[1]}"](around:$radius,$lat,$lon););out center 30;';
    for (final host in ['https://overpass-api.de/api/interpreter', 'https://overpass.kumi.systems/api/interpreter']) {
      try {
        final r = await http.post(Uri.parse(host), headers: _ua, body: {'data': q}).timeout(const Duration(seconds: 25));
        if (r.statusCode != 200) continue;
        final els = (jsonDecode(r.body) as Map<String, dynamic>)['elements'] as List;
        final out = <Place>[];
        for (final e in els) {
          final m = e as Map<String, dynamic>;
          final la = (m['lat'] ?? (m['center'] as Map?)?['lat']) as num?;
          final lo = (m['lon'] ?? (m['center'] as Map?)?['lon']) as num?;
          if (la == null || lo == null) continue;
          final tags = (m['tags'] as Map?) ?? {};
          final name = (Settings.i.ar ? (tags['name:ar'] ?? tags['name']) : (tags['name:en'] ?? tags['name']))?.toString() ?? '';
          out.add(Place(name.isEmpty ? tr('بدون اسم', 'unnamed') : name, la.toDouble(), lo.toDouble(), dist(lat, lon, la.toDouble(), lo.toDouble())));
        }
        out.sort((a, b) => a.dist.compareTo(b.dist));
        return out.take(8).toList();
      } catch (_) {}
    }
    return [];
  }

  /// Walking route from routing.openstreetmap.de (OSRM, free, best effort).
  static Future<List<RouteStep>?> route(double la1, double lo1, double la2, double lo2) async {
    try {
      final r = await http.get(Uri.parse('https://routing.openstreetmap.de/routed-foot/route/v1/foot/$lo1,$la1;$lo2,$la2?overview=full&geometries=geojson&steps=true'), headers: _ua).timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) return null;
      final m = jsonDecode(r.body) as Map<String, dynamic>;
      final route0 = (m['routes'] as List).first as Map<String, dynamic>;
      final legs = route0['legs'] as List;
      try {
        routeLine = [for (final c in ((route0['geometry'] as Map<String, dynamic>)['coordinates'] as List)) [((c as List)[1] as num).toDouble(), (c[0] as num).toDouble()]];
      } catch (_) {
        routeLine = [];
      }
      final steps = <RouteStep>[];
      for (final st in (legs.first as Map<String, dynamic>)['steps'] as List) {
        final s = st as Map<String, dynamic>;
        final man = s['maneuver'] as Map<String, dynamic>;
        final loc = man['location'] as List;
        steps.add(RouteStep(_phrase(man['type']?.toString() ?? '', man['modifier']?.toString() ?? '', s['name']?.toString() ?? ''), (loc[1] as num).toDouble(), (loc[0] as num).toDouble(), (s['distance'] as num).toDouble()));
      }
      return steps;
    } catch (_) {
      return null;
    }
  }

  static String _phrase(String type, String mod, String street) {
    final ar = Settings.i.ar;
    String dir = '';
    switch (mod) {
      case 'left':
        dir = ar ? 'لليسار' : 'left';
      case 'right':
        dir = ar ? 'لليمين' : 'right';
      case 'slight left':
        dir = ar ? 'انحراف خفيف لليسار' : 'slight left';
      case 'slight right':
        dir = ar ? 'انحراف خفيف لليمين' : 'slight right';
      case 'sharp left':
        dir = ar ? 'لليسار بحدة' : 'sharp left';
      case 'sharp right':
        dir = ar ? 'لليمين بحدة' : 'sharp right';
      case 'uturn':
        dir = ar ? 'ارجع للخلف' : 'make a U-turn';
      case 'straight':
        dir = ar ? 'استمر للأمام' : 'continue straight';
    }
    final onto = street.isEmpty ? '' : (ar ? ' إلى $street' : ' onto $street');
    if (type == 'depart') return ar ? 'ابدأ المشي${onto}' : 'Start walking$onto';
    if (type == 'arrive') return ar ? 'وصلت إلى وجهتك' : 'You have arrived';
    if (dir.isEmpty) return ar ? 'استمر$onto' : 'Continue$onto';
    if (mod == 'straight' || mod == 'uturn') return '$dir$onto';
    return ar ? 'در $dir$onto' : 'Turn $dir$onto';
  }

  static String osmLink(double lat, double lon) => 'https://www.openstreetmap.org/?mlat=$lat&mlon=$lon#map=18/$lat/$lon';
  static double rad(double d) => d * math.pi / 180;
}
