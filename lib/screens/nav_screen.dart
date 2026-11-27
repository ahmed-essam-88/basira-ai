import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/arabic.dart';
import '../core/commands.dart';
import '../core/db.dart';
import '../core/geo.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';
import 'emergency.dart';

Future<double?> heading() async {
  try {
    final s = FlutterCompass.events;
    if (s == null) return null;
    final e = await s.first.timeout(const Duration(seconds: 2));
    return e.heading == null ? null : (e.heading! + 360) % 360;
  } catch (_) {
    return null;
  }
}

const poiTypes = <String, List<String>>{
  'amenity=pharmacy': ['صيدلية', 'pharmacy'],
  'amenity=hospital': ['مستشفى', 'hospital'],
  'amenity=clinic': ['عيادة', 'clinic'],
  'amenity=school': ['مدرسة', 'school'],
  'amenity=restaurant': ['مطعم', 'restaurant'],
  'shop=supermarket': ['سوبر ماركت', 'supermarket'],
  'amenity=atm': ['ماكينة صراف', 'ATM'],
  'amenity=bank': ['بنك', 'bank'],
  'amenity=place_of_worship': ['مسجد أو كنيسة', 'place of worship'],
  'highway=bus_stop': ['موقف أتوبيس', 'bus stop'],
  'amenity=police': ['قسم شرطة', 'police station'],
};

class NavScreen extends StatefulWidget {
  const NavScreen({super.key, this.autoType});
  final String? autoType;
  @override
  State<NavScreen> createState() => _NavScreenState();
}

class _NavScreenState extends State<NavScreen> {
  bool busy = false;
  String out = '';
  final q = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.autoType != null) {
        _nearby(widget.autoType!, go: true);
      } else {
        Voice.i.speak(tr('الملاحة. تنبيه: لا أحل محل العصا البيضاء، ولا تعبر الطريق بناءً على التطبيق وحده.', 'Navigation. Warning: I do not replace a white cane, and never cross a road based on the app alone.'));
      }
    });
  }

  Future<void> _say(String t) async {
    if (mounted) setState(() => out = t);
    await Voice.i.speak(t);
  }

  Future<void> _where() async {
    setState(() => busy = true);
    final p = await Geo.here();
    if (p == null) {
      if (mounted) setState(() => busy = false);
      return _say(Geo.lastError);
    }
    final a = await Geo.address(p.latitude, p.longitude);
    if (mounted) setState(() => busy = false);
    await _say(a == null ? tr('موقعك: خط عرض ${p.latitude.toStringAsFixed(4)} وخط طول ${p.longitude.toStringAsFixed(4)}. الدقة حوالي ${p.accuracy.round()} متر.', 'Your position: latitude ${p.latitude.toStringAsFixed(4)}, longitude ${p.longitude.toStringAsFixed(4)}. Accuracy about ${p.accuracy.round()} meters.') : tr('أنت قرب: $a. الدقة حوالي ${p.accuracy.round()} متر.', 'You are near: $a. Accuracy about ${p.accuracy.round()} meters.'));
  }

  Future<void> _nearby(String tag, {bool go = false}) async {
    setState(() => busy = true);
    final names = poiTypes[tag]!;
    final p = await Geo.here();
    if (p == null) {
      if (mounted) setState(() => busy = false);
      return _say(Geo.lastError);
    }
    final list = await Geo.nearby(tag, p.latitude, p.longitude);
    final h = await heading();
    if (mounted) setState(() => busy = false);
    final nm = Settings.i.ar ? names[0] : names[1];
    if (list.isEmpty) {
      return _say(tr('لم أجد $nm خلال ٢ كيلومتر، أو لا يوجد إنترنت.', 'No $nm found within 2 km, or there is no internet.'));
    }
    final parts = <String>[];
    for (var i = 0; i < list.length && i < 4; i++) {
      final pl = list[i];
      final b = Geo.bearing(p.latitude, p.longitude, pl.lat, pl.lon);
      parts.add('${i + 1}. ${pl.name}، ${Geo.meters(pl.dist)}، ${Geo.relative(b, h)}');
    }
    await _say(tr('أقرب $nm: ', 'Nearest $nm: ') + parts.join('. ') + tr('. المسافات بخط مستقيم.', '. Distances are straight-line.'));
    if (go && mounted) {
      await Voice.i.speak(tr('سأبدأ التوجيه إلى أقرب واحدة.', 'Starting guidance to the nearest one.'), interrupt: false);
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => GuidanceScreen(dest: list.first)));
    }
  }

  Future<void> _gotoSearch() async {
    var text = q.text.trim();
    if (text.isEmpty) {
      final t = await Voice.i.listenOnce();
      if (t == null) return _say(tr('قل اسم المكان.', 'Say the place name.'));
      text = t;
      q.text = t;
    }
    setState(() => busy = true);
    final p = await Geo.here();
    if (p == null) {
      if (mounted) setState(() => busy = false);
      return _say(Geo.lastError);
    }
    final pl = await Geo.search(text, p.latitude, p.longitude);
    if (mounted) setState(() => busy = false);
    if (pl == null) return _say(tr('لم أجد "$text".', 'Could not find "$text".'));
    pl.dist = Geo.dist(p.latitude, p.longitude, pl.lat, pl.lon);
    await _say(tr('وجدت ${pl.name} على بعد ${Geo.meters(pl.dist)}.', 'Found ${pl.name}, ${Geo.meters(pl.dist)} away.'));
    if (mounted) await Navigator.of(context).push(MaterialPageRoute(builder: (_) => GuidanceScreen(dest: pl)));
  }

  Future<void> _saveHere() async {
    final p = await Geo.here();
    if (p == null) return _say(Geo.lastError);
    var name = q.text.trim();
    if (name.isEmpty) {
      await Voice.i.speak(tr('قل اسماً لهذا المكان.', 'Say a name for this place.'));
      name = (await Voice.i.listenOnce()) ?? '';
    }
    if (name.isEmpty) return _say(tr('لم أحفظ لأنه لا يوجد اسم.', 'Not saved, no name given.'));
    await Db.i.add(Item(kind: 'place', a: name, b: '${p.latitude},${p.longitude}'));
    await _say(tr('حفظت المكان باسم $name.', 'Saved this place as $name.'));
  }

  Future<void> _share() async {
    final p = await Geo.here();
    if (p == null) return _say(Geo.lastError);
    final cs = Settings.i.contacts;
    if (cs.isEmpty) return _say(tr('أضف جهة اتصال طوارئ أولاً من شاشة الطوارئ.', 'Add an emergency contact first from the emergency screen.'));
    final first = cs.first.split('|');
    final msg = tr('موقعي الحالي: ', 'My current location: ') + Geo.osmLink(p.latitude, p.longitude);
    await _say(tr('سأفتح رسالة إلى ${first.first} وفيها موقعك. اضغط إرسال بنفسك.', 'Opening a message to ${first.first} with your location. You press send yourself.'));
    await sendSms(first[1], msg);
  }

  Future<void> _savedPlaces() async {
    final items = await Db.i.list('place');
    if (!mounted) return;
    if (items.isEmpty) return _say(tr('لا توجد أماكن محفوظة.', 'No saved places.'));
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SavedPlaces(items: items)));
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('الملاحة والموقع', 'Navigation'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        if (busy) const LinearProgressIndicator(),
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(tr('تنبيه أمان: GPS والبوصلة تقديرية وقد تخطئ عدة أمتار. لا أكتشف العوائق ولا أقول لك متى تعبر الطريق. استخدم العصا البيضاء أو مرافقاً.', 'Safety: GPS and compass are approximate and can be off by several meters. I do not detect obstacles and never tell you when to cross a road. Use your cane or a companion.'), style: const TextStyle(fontSize: 16)))),
        const SizedBox(height: 10),
        WideButton(icon: Icons.my_location_rounded, label: tr('أين أنا؟', 'Where am I?'), onTap: _where),
        const SizedBox(height: 10),
        for (final e in poiTypes.entries) ...[
          WideButton(icon: Icons.near_me_rounded, label: '${tr('أقرب', 'Nearest')} ${Settings.i.ar ? e.value[0] : e.value[1]}', onTap: () => _nearby(e.key)),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        TextField(controller: q, style: const TextStyle(fontSize: 18), decoration: InputDecoration(labelText: tr('اسم مكان أو عنوان', 'Place name or address'))),
        const SizedBox(height: 8),
        WideButton(icon: Icons.directions_walk_rounded, label: tr('وجّهني إلى مكان (سيراً)', 'Guide me to a place (walking)'), onTap: _gotoSearch),
        const SizedBox(height: 10),
        WideButton(icon: Icons.bookmark_add_rounded, label: tr('احفظ مكاني الحالي', 'Save my current place'), onTap: _saveHere),
        const SizedBox(height: 10),
        WideButton(icon: Icons.bookmarks_rounded, label: tr('أماكني المحفوظة', 'My saved places'), onTap: _savedPlaces),
        const SizedBox(height: 10),
        WideButton(icon: Icons.share_location_rounded, label: tr('أرسل موقعي لجهة طوارئ', 'Send my location to an emergency contact'), onTap: _share),
        const SizedBox(height: 14),
        Text(tr('الخرائط من OpenStreetMap (مجانية). المواصلات العامة غير متاحة لعدم وجود بيانات مجانية موثوقة لمصر.', 'Maps data from OpenStreetMap (free). Public transport is not available: no reliable free data for Egypt.'), style: const TextStyle(fontSize: 14)),
        if (out.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Semantics(liveRegion: true, child: Text(out, style: const TextStyle(fontSize: 18)))),
      ]),
    );
  }
}

class SavedPlaces extends StatelessWidget {
  const SavedPlaces({super.key, required this.items});
  final List<Item> items;
  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('أماكني المحفوظة', 'My saved places'),
      child: ListView(children: [
        for (final it in items)
          ListTile(
            minTileHeight: 68,
            title: Text(it.a, style: const TextStyle(fontSize: 20)),
            subtitle: Text(tr('اضغط للتوجيه إلى هنا', 'Tap to be guided here')),
            onTap: () {
              final ll = it.b.split(',');
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => GuidanceScreen(dest: Place(it.a, double.parse(ll[0]), double.parse(ll[1])))));
            },
          ),
      ]),
    );
  }
}

/// Spoken correction so the user faces [bearing] given the phone [h]eading. Empty when no compass.
String turnCue(double bearing, double? h) {
  if (h == null) return '';
  final d = (bearing - h + 540) % 360 - 180;
  final a = d.abs();
  final right = d > 0;
  if (a < 20) return tr('اتجاهك صحيح، امشِ للأمام.', 'You are facing the right way, walk ahead.');
  if (a < 60) return right ? tr('لف قليلاً لليمين.', 'Turn slightly right.') : tr('لف قليلاً لليسار.', 'Turn slightly left.');
  if (a < 135) return right ? tr('لف لليمين.', 'Turn right.') : tr('لف لليسار.', 'Turn left.');
  return right ? tr('لف للخلف من ناحية اليمين.', 'Turn around, to your right.') : tr('لف للخلف من ناحية اليسار.', 'Turn around, to your left.');
}

/// Set while walking guidance is open; the voice command "stop guidance" calls it.
VoidCallback? stopGuidance;

String limitsLine() => tr(
    'تنبيه قبل البدء: هذا التوجيه تقريبي، والموقع والبوصلة قد يخطئان. لا يكشف العوائق ولا يرشدك لعبور الشارع، ولا يغني عن العصا أو الكلب المرشد أو مرافق. هذه نسخة تجريبية لم تُختبر مع مكفوفين.',
    'Before we start: this guidance is approximate, and GPS and compass can be wrong. It does not detect obstacles, does not guide you across streets, and does not replace a cane, guide dog or companion. This is an experimental version not yet tested with blind users.');

/// Live walking guidance: announces turns and distance, arrival, using GPS and the compass.
class GuidanceScreen extends StatefulWidget {
  const GuidanceScreen({super.key, required this.dest});
  final Place dest;
  @override
  State<GuidanceScreen> createState() => _GuidanceScreenState();
}

class _GuidanceScreenState extends State<GuidanceScreen> {
  List<RouteStep> steps = [];
  int idx = 0;
  StreamSubscription<Position>? sub;
  String status = '';
  bool arrived = false;
  DateTime lastSpoke = DateTime.fromMillisecondsSinceEpoch(0);
  double? lastDist;
  double? curH;
  StreamSubscription<CompassEvent>? compassSub;
  int offCount = 0;
  DateTime lastFix = DateTime.now();
  DateTime lastCompass = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime lastWarn = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? watchdog;
  bool paused = false;
  DateTime lastReroute = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime lastCue = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    compassSub = FlutterCompass.events?.listen((e) {
      if (e.heading != null) {
        curH = (e.heading! + 360) % 360;
        lastCompass = DateTime.now();
      }
    });
    stopGuidance = () {
      if (mounted) Navigator.of(context).maybePop();
    };
    _start();
  }

  Future<void> _say(String t) async {
    if (mounted) setState(() => status = t);
    lastSpoke = DateTime.now();
    await Voice.i.speak(t);
  }

  Future<void> _start() async {
    await _say(limitsLine());
    final p = await Geo.here();
    if (p == null) return _say(Geo.lastError);
    final d = widget.dest;
    final r = await Geo.route(p.latitude, p.longitude, d.lat, d.lon);
    if (r == null || r.isEmpty) {
      final b = Geo.bearing(p.latitude, p.longitude, d.lat, d.lon);
      final dist = Geo.dist(p.latitude, p.longitude, d.lat, d.lon);
      await _say(tr('لم أحصل على مسار مفصل (لا يوجد إنترنت أو الخدمة مشغولة). الوجهة ${Geo.meters(dist)} باتجاه ${Geo.compass(b)}. سأحدّثك بالاتجاه والمسافة أثناء مشيك.', 'No detailed route (offline or service busy). Destination is ${Geo.meters(dist)} to the ${Geo.compass(b)}. I will update direction and distance as you walk.'));
    } else {
      steps = r;
      final total = r.fold<double>(0, (a, s) => a + s.meters);
      await _say(tr('المسار إلى ${d.name}: حوالي ${Geo.meters(total)} سيراً. ${steps.first.text}. ثم ${steps.length > 1 ? Geo.meters(steps.first.meters) : ''}.', 'Route to ${d.name}: about ${Geo.meters(total)} on foot. ${steps.first.text}. ${steps.length > 1 ? 'Then ${Geo.meters(steps.first.meters)}.' : ''}'));
    }
    final h0 = DateTime.now().difference(lastCompass).inSeconds < 5 ? curH : await heading();
    final tgt = steps.length > 1 ? steps[1] : null;
    final b0 = tgt != null ? Geo.bearing(p.latitude, p.longitude, tgt.lat, tgt.lon) : Geo.bearing(p.latitude, p.longitude, d.lat, d.lon);
    final c0 = turnCue(b0, h0);
    if (c0.isNotEmpty) await _say(c0);
    sub = Geolocator.getPositionStream(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5)).listen(_onPos, onError: (_) => _lost());
    lastFix = DateTime.now();
    watchdog = Timer.periodic(const Duration(seconds: 8), (_) => _watch());
  }

  Future<void> _onPos(Position p) async {
    if (arrived) return;
    lastFix = DateTime.now();
    final age = DateTime.now().difference(p.timestamp).inSeconds;
    if (age > 15 || p.accuracy > 50) {
      paused = true;
      if (DateTime.now().difference(lastWarn).inSeconds > 20) {
        lastWarn = DateTime.now();
        await _say(tr('الإشارة ضعيفة، دقة الموقع ${p.accuracy.round()} متر. أوقفت التوجيه مؤقتاً. قف في مكان آمن وانتظر.', 'GPS signal is weak, accuracy ${p.accuracy.round()} meters. Directions are paused. Stop in a safe place and wait.'));
      }
      return;
    }
    if (paused) {
      paused = false;
      await _say(tr('عادت الإشارة. أكمل التوجيه.', 'Signal is back. Continuing guidance.'));
    }
    final d = widget.dest;
    final toDest = Geo.dist(p.latitude, p.longitude, d.lat, d.lon);
    if (toDest < 25) {
      arrived = true;
      await _say(tr('وصلت إلى ${d.name} تقريباً. الدقة حوالي ${p.accuracy.round()} متر.', 'You have arrived at ${d.name}, approximately. Accuracy about ${p.accuracy.round()} meters.'));
      return;
    }
    if (Geo.routeLine.isNotEmpty && p.accuracy < 35) {
      offCount = Geo.distToLine(p.latitude, p.longitude) > 45 ? offCount + 1 : 0;
      if (offCount >= 3 && DateTime.now().difference(lastReroute).inSeconds > 25) {
        offCount = 0;
        lastReroute = DateTime.now();
        await _reroute(p);
        return;
      }
    }
    if (steps.isNotEmpty && idx + 1 < steps.length) {
      final nxt = steps[idx + 1];
      final dn = Geo.dist(p.latitude, p.longitude, nxt.lat, nxt.lon);
      if (dn < 25) {
        idx++;
        final after = idx + 1 < steps.length ? steps[idx + 1] : null;
        await _say('${nxt.text}${after != null ? tr('. بعدها ${Geo.meters(nxt.meters)}', '. Then ${Geo.meters(nxt.meters)}') : ''}');
        return;
      }
      if (dn < 60 && DateTime.now().difference(lastSpoke).inSeconds > 8) {
        await _say(tr('بعد ${Geo.meters(dn)}: ${nxt.text}', 'In ${Geo.meters(dn)}: ${nxt.text}'));
        return;
      }
    }
    final compassOk = DateTime.now().difference(lastCompass).inSeconds < 5;
    if (curH != null && compassOk && p.speed > 0.4 && DateTime.now().difference(lastCue).inSeconds >= 8 && DateTime.now().difference(lastSpoke).inSeconds >= 5) {
      final tp = (idx + 1 < steps.length) ? steps[idx + 1] : null;
      final bt = tp != null ? Geo.bearing(p.latitude, p.longitude, tp.lat, tp.lon) : Geo.bearing(p.latitude, p.longitude, d.lat, d.lon);
      final diff = ((bt - curH! + 540) % 360 - 180).abs();
      if (diff > 45) {
        lastCue = DateTime.now();
        await _say(turnCue(bt, curH));
        return;
      }
    }
    if (DateTime.now().difference(lastSpoke).inSeconds > 25) {
      final h = await heading();
      final b = Geo.bearing(p.latitude, p.longitude, d.lat, d.lon);
      await _say(tr('باقي ${Geo.meters(toDest)}. الوجهة ${Geo.relative(b, h)}.', '${Geo.meters(toDest)} left. Destination is ${Geo.relative(b, h)}.'));
    }
    lastDist = toDest;
  }

  Future<void> _lost() async {
    if (arrived) return;
    paused = true;
    await _say(tr('فقدت الموقع أو الإذن. أوقفت التوجيه. قف في مكان آمن، وتأكد أن الموقع مفعّل وأن الإذن مسموح.', 'Location or permission was lost. Guidance is stopped. Stop in a safe place and check that location is on and permitted.'));
  }

  Future<void> _watch() async {
    if (arrived || !mounted) return;
    final perm = await Geolocator.checkPermission();
    final svc = await Geolocator.isLocationServiceEnabled();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever || !svc) {
      if (DateTime.now().difference(lastWarn).inSeconds > 20) {
        lastWarn = DateTime.now();
        await _lost();
      }
      return;
    }
    if (DateTime.now().difference(lastFix).inSeconds > 25 && DateTime.now().difference(lastWarn).inSeconds > 25) {
      lastWarn = DateTime.now();
      paused = true;
      await _say(tr('لم أستقبل موقعاً منذ ${DateTime.now().difference(lastFix).inSeconds} ثانية. التوجيه متوقف مؤقتاً. قف في مكان آمن.', 'No location for ${DateTime.now().difference(lastFix).inSeconds} seconds. Guidance is paused. Stop in a safe place.'));
    }
    if (curH == null || DateTime.now().difference(lastCompass).inSeconds > 15) {
      if (DateTime.now().difference(lastWarn).inSeconds > 40) {
        lastWarn = DateTime.now();
        await _say(tr('البوصلة غير متاحة. لن أعطيك اتجاهات لف، فقط المسافة والخطوات.', 'The compass is not available. I will not give turn-to-face cues, only distance and route steps.'));
      }
    }
  }

  Future<void> _reroute(Position p) async {
    final d = widget.dest;
    await _say(tr('خرجت عن المسار. أعيد حساب المسار.', 'You left the route. Recalculating.'));
    final r = await Geo.route(p.latitude, p.longitude, d.lat, d.lon);
    if (r != null && r.isNotEmpty) {
      steps = r;
      idx = 0;
      final nx = steps.length > 1 ? steps[1] : null;
      final b = nx != null ? Geo.bearing(p.latitude, p.longitude, nx.lat, nx.lon) : Geo.bearing(p.latitude, p.longitude, d.lat, d.lon);
      await _say('${steps.first.text}. ${turnCue(b, curH ?? await heading())}');
    } else {
      final b = Geo.bearing(p.latitude, p.longitude, d.lat, d.lon);
      await _say(tr('لم أستطع إعادة حساب المسار. الوجهة ${Geo.relative(b, curH)}، على بعد ${Geo.meters(Geo.dist(p.latitude, p.longitude, d.lat, d.lon))}.', 'Could not recalculate. Destination is ${Geo.relative(b, curH)}, ${Geo.meters(Geo.dist(p.latitude, p.longitude, d.lat, d.lon))} away.'));
    }
  }

  @override
  void dispose() {
    stopGuidance = null;
    watchdog?.cancel();
    compassSub?.cancel();
    sub?.cancel();
    Voice.i.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: widget.dest.name,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Semantics(liveRegion: true, child: Text(status.isEmpty ? tr('جاري تحديد المسار...', 'Preparing route...') : status, style: const TextStyle(fontSize: 24, height: 1.6))),
        const SizedBox(height: 16),
        WideButton(icon: Icons.mic_rounded, label: tr('قل أمراً (مثل: وقف التوجيه)', 'Say a command (e.g. stop guidance)'), onTap: () async {
          await Voice.i.stop();
          final t = await Voice.i.listenOnce();
          if (t == null || t.trim().isEmpty) return;
          final r = await Commands.run(t);
          if (r.isNotEmpty) await Voice.i.speak(r);
        }),
        const SizedBox(height: 10),
        WideButton(icon: Icons.replay_rounded, label: tr('كرر آخر توجيه', 'Repeat last instruction'), onTap: () => Voice.i.speak(status)),
        const SizedBox(height: 10),
        WideButton(icon: Icons.my_location_rounded, label: tr('كم باقي؟', 'How far is left?'), onTap: () async {
          final p = await Geo.here();
          if (p == null) return;
          final h = await heading();
          final b = Geo.bearing(p.latitude, p.longitude, widget.dest.lat, widget.dest.lon);
          _say(tr('باقي ${Geo.meters(Geo.dist(p.latitude, p.longitude, widget.dest.lat, widget.dest.lon))}. الوجهة ${Geo.relative(b, h)}.', '${Geo.meters(Geo.dist(p.latitude, p.longitude, widget.dest.lat, widget.dest.lon))} left. Destination is ${Geo.relative(b, h)}.'));
        }),
        const SizedBox(height: 10),
        WideButton(icon: Icons.map_rounded, label: tr('افتح في تطبيق الخرائط', 'Open in a maps app'), onTap: () => launchUrl(Uri.parse('geo:${widget.dest.lat},${widget.dest.lon}?q=${widget.dest.lat},${widget.dest.lon}(${Uri.encodeComponent(widget.dest.name)})'))),
        const SizedBox(height: 10),
        WideButton(icon: Icons.stop_circle_rounded, danger: true, label: tr('إنهاء التوجيه', 'Stop guidance'), onTap: () => Navigator.pop(context)),
        const SizedBox(height: 16),
        Text(tr('هذا توجيه تقريبي ولا يكشف العوائق. البوصلة تحتاج الموبايل ثابتاً في يدك وأفقياً. لا تعبر الطريق اعتماداً على التطبيق، واستخدم العصا أو مرافقاً.', 'This guidance is approximate and does not detect obstacles. The compass needs the phone held steady and flat in your hand. Do not cross roads based on the app; use your cane or a companion.'), style: const TextStyle(fontSize: 14)),
      ]),
    );
  }
}

void registerNavCommands() {
  extraHandlers.addAll([
    (raw, n) async {
      if (has(n, ['اقرب', 'nearest', 'nearby', 'closest', 'near me'])) {
        const map = {
          'صيدليه': 'amenity=pharmacy', 'pharmacy': 'amenity=pharmacy', 'مستشفي': 'amenity=hospital', 'hospital': 'amenity=hospital',
          'عياده': 'amenity=clinic', 'clinic': 'amenity=clinic', 'مدرسه': 'amenity=school', 'school': 'amenity=school', 'مطعم': 'amenity=restaurant',
          'restaurant': 'amenity=restaurant', 'سوبر': 'shop=supermarket', 'supermarket': 'shop=supermarket', 'ماكينه': 'amenity=atm', 'atm': 'amenity=atm',
          'بنك': 'amenity=bank', 'bank': 'amenity=bank', 'مسجد': 'amenity=place_of_worship', 'mosque': 'amenity=place_of_worship', 'كنيسه': 'amenity=place_of_worship',
          'موقف': 'highway=bus_stop', 'bus stop': 'highway=bus_stop', 'شرطه': 'amenity=police', 'police': 'amenity=police',
        };
        for (final e in map.entries) {
          if (n.contains(e.key)) {
            await go(NavScreen(autoType: e.value));
            return '';
          }
        }
      }
      if (stopGuidance != null && has(n, ['وقف', 'الغي', 'انهي', 'خلاص', 'stop', 'cancel'])) {
        stopGuidance!();
        return tr('أوقفت التوجيه.', 'Guidance stopped.');
      }
      if (has(n, ['وصلني', 'خدني', 'عايز اروح', 'اريد ان اذهب', 'اروح', 'navigate to', 'take me to', 'guide me to', 'directions to', 'go to'])) {
        var dest = after(raw, n, ['وصلني الي', 'وصلني ل', 'وصلني', 'خدني الي', 'خدني ل', 'خدني', 'عايز اروح ل', 'عايز اروح', 'اروح الي', 'اروح ل', 'اروح', 'navigate to', 'take me to', 'guide me to', 'directions to', 'go to']);
        dest = dest.replaceAll(RegExp(r'^(الي|الى|ل|to)\s+'), '').trim();
        if (dest.isNotEmpty) {
          final p = await Geo.here();
          if (p == null) return Geo.lastError;
          Place? pl;
          for (final it in await Db.i.list('place')) {
            if (normalize(it.a).contains(normalize(dest)) || normalize(dest).contains(normalize(it.a))) {
              final c = it.b.split(',');
              if (c.length == 2) pl = Place(it.a, double.parse(c[0]), double.parse(c[1]));
              break;
            }
          }
          pl ??= await Geo.search(dest, p.latitude, p.longitude);
          if (pl == null) return tr('لم أجد "$dest". قل اسماً أوضح مع المنطقة.', 'I could not find "$dest". Say a clearer name with the area.');
          final dd = Geo.dist(p.latitude, p.longitude, pl.lat, pl.lon);
          if (dd > 20000) return tr('${pl.name} بعيدة جداً: ${Geo.meters(dd)}. التوجيه سيراً للمسافات القصيرة فقط. قل اسماً أقرب.', '${pl.name} is too far: ${Geo.meters(dd)}. Walking guidance is for short distances. Say a closer place.');
          await Voice.i.speak(tr('وجدت ${pl.name} على بعد ${Geo.meters(dd)}. أبدأ التوجيه. تذكر: التطبيق تقريبي ولا يكشف العوائق، استخدم العصا.', 'Found ${pl.name}, ${Geo.meters(dd)} away. Starting guidance. Remember: approximate, no obstacle detection, use your cane.'));
          await go(GuidanceScreen(dest: pl));
          return '';
        }
      }
      if (has(n, ['اروح', 'وصلني', 'وجهني', 'اوصل', 'navigate', 'take me', 'guide me', 'directions'])) {
        await go(const NavScreen());
        return tr('فتحت الملاحة. اكتب أو قل اسم المكان.', 'Opened navigation. Type or say the place name.');
      }
      if (has(n, ['اين انا', 'انا فين', 'موقعي', 'where am i', 'my location', 'current location'])) {
        await go(const NavScreen());
        return '';
      }
      if (has(n, ['الملاحه', 'خريطه', 'navigation', 'map'])) {
        await go(const NavScreen());
        return tr('فتحت الملاحة.', 'Opened navigation.');
      }
      return null;
    },
  ]);
}
