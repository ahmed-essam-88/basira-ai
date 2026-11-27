import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'arabic.dart';
import 'settings.dart';

/// On-device vision (Google ML Kit, free, runs offline after install) plus free helpers.
class Vision {
  Vision._();
  static final Vision i = Vision._();
  final ImagePicker _picker = ImagePicker();
  OnDeviceTranslator? _tr;
  bool _trReady = false;

  Future<String?> capture({bool gallery = false}) async {
    if (!gallery) {
      final st = await Permission.camera.request();
      if (!st.isGranted) return null;
    }
    final x = await _picker.pickImage(source: gallery ? ImageSource.gallery : ImageSource.camera, maxWidth: 1600, imageQuality: 90);
    return x?.path;
  }

  Future<ui.Image> _decode(String path) async {
    final bytes = await File(path).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final f = await codec.getNextFrame();
    return f.image;
  }

  /// Translates English labels to Arabic when the language pack is available (free, downloaded once).
  Future<String> toArabic(String en) async {
    final d = _dict[en.toLowerCase()];
    if (d != null) return d;
    try {
      _tr ??= OnDeviceTranslator(sourceLanguage: TranslateLanguage.english, targetLanguage: TranslateLanguage.arabic);
      if (!_trReady) {
        final mm = OnDeviceTranslatorModelManager();
        final ok = await mm.isModelDownloaded(TranslateLanguage.arabic.bcpCode) && await mm.isModelDownloaded(TranslateLanguage.english.bcpCode);
        if (!ok) {
          await mm.downloadModel(TranslateLanguage.english.bcpCode);
          await mm.downloadModel(TranslateLanguage.arabic.bcpCode);
        }
        _trReady = true;
      }
      return await _tr!.translateText(en);
    } catch (_) {
      return en;
    }
  }

  Future<String> label(String en) => Settings.i.ar ? toArabic(en) : Future.value(en);

  static const _dict = <String, String>{
    'chair': 'كرسي', 'table': 'طاولة', 'door': 'باب', 'window': 'شباك', 'bed': 'سرير', 'couch': 'كنبة', 'sofa': 'كنبة',
    'cup': 'كوب', 'mug': 'كوب', 'bottle': 'زجاجة', 'phone': 'موبايل', 'mobile phone': 'موبايل', 'laptop': 'لابتوب', 'computer': 'كمبيوتر',
    'key': 'مفتاح', 'keys': 'مفاتيح', 'car': 'سيارة', 'bicycle': 'عجلة', 'dog': 'كلب', 'cat': 'قطة', 'person': 'شخص', 'plant': 'نبات',
    'food': 'أكل', 'fruit': 'فاكهة', 'book': 'كتاب', 'television': 'تلفزيون', 'tv': 'تلفزيون', 'stairs': 'سلم', 'shoe': 'حذاء',
    'bag': 'شنطة', 'clock': 'ساعة', 'lamp': 'لمبة', 'wall': 'حيطة', 'floor': 'أرضية', 'room': 'غرفة', 'furniture': 'أثاث',
    'home good': 'أغراض منزلية', 'fashion good': 'ملابس أو إكسسوارات', 'place': 'مكان', 'building': 'مبنى', 'tree': 'شجرة',
    'sky': 'سماء', 'road': 'طريق', 'street': 'شارع', 'pen': 'قلم', 'glasses': 'نظارة', 'spoon': 'معلقة', 'fork': 'شوكة', 'knife': 'سكينة',
    'plate': 'طبق', 'bowl': 'وعاء', 'pillow': 'مخدة', 'shelf': 'رف', 'refrigerator': 'ثلاجة', 'oven': 'فرن', 'sink': 'حوض',
    'toilet': 'مرحاض', 'mirror': 'مراية', 'curtain': 'ستارة', 'carpet': 'سجادة', 'bus': 'أتوبيس', 'truck': 'عربية نقل', 'motorcycle': 'موتوسيكل',
    'wheel': 'عجلة', 'sign': 'لافتة', 'text': 'نص', 'bread': 'عيش', 'pizza': 'بيتزا', 'rice': 'رز', 'tea': 'شاي', 'coffee': 'قهوة',
  };

  /// Arabic/English object names a user may ask for, mapped to ML Kit label words.
  static const askMap = <String, List<String>>{
    'مفتاح': ['key'], 'مفاتيح': ['key'], 'موبايل': ['mobile phone', 'phone'], 'تليفون': ['mobile phone', 'phone'], 'كوب': ['cup', 'mug', 'drinkware'],
    'كباية': ['cup', 'mug', 'drinkware'], 'كرسي': ['chair'], 'باب': ['door'], 'طاولة': ['table'], 'ترابيزة': ['table'], 'سرير': ['bed'],
    'كنبة': ['couch', 'sofa'], 'لابتوب': ['laptop', 'computer'], 'كتاب': ['book'], 'زجاجة': ['bottle'], 'ازازة': ['bottle'], 'شباك': ['window'],
    'نظارة': ['glasses'], 'قلم': ['pen'], 'شنطة': ['bag', 'handbag'], 'حذاء': ['shoe', 'footwear'], 'جزمة': ['shoe', 'footwear'],
    'key': ['key'], 'keys': ['key'], 'phone': ['mobile phone', 'phone'], 'cup': ['cup', 'mug'], 'mug': ['cup', 'mug'], 'chair': ['chair'], 'door': ['door'],
    'table': ['table'], 'bed': ['bed'], 'laptop': ['laptop'], 'book': ['book'], 'bottle': ['bottle'], 'window': ['window'], 'glasses': ['glasses'], 'bag': ['bag', 'handbag'],
  };

  /// Describes a still photo: objects with position and size plus scene labels.
  Future<String> describe(String path) async {
    final ar = Settings.i.ar;
    final img = await _decode(path);
    final w = img.width.toDouble();
    final h = img.height.toDouble();
    final input = InputImage.fromFilePath(path);

    final det = ObjectDetector(options: ObjectDetectorOptions(mode: DetectionMode.single, classifyObjects: true, multipleObjects: true));
    final lab = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.6));
    final parts = <String>[];
    try {
      final objs = await det.processImage(input);
      for (final o in objs) {
        final c = o.boundingBox.center;
        final area = (o.boundingBox.width * o.boundingBox.height) / (w * h);
        final x = c.dx / w;
        final y = c.dy / h;
        final horiz = x < 0.36 ? (ar ? 'على اليسار' : 'on the left') : (x > 0.64 ? (ar ? 'على اليمين' : 'on the right') : (ar ? 'في المنتصف أمامك' : 'in front of you'));
        final vert = y < 0.3 ? (ar ? 'في الأعلى' : 'at the top') : (y > 0.7 ? (ar ? 'في الأسفل' : 'at the bottom') : '');
        final size = area > 0.35 ? (ar ? 'قريب' : 'near') : (area < 0.06 ? (ar ? 'بعيد أو صغير' : 'far or small') : '');
        String name = ar ? 'جسم' : 'an object';
        if (o.labels.isNotEmpty) {
          final best = (o.labels.toList()..sort((a, b) => b.confidence.compareTo(a.confidence))).first;
          if (best.confidence >= 0.5) name = await label(best.text);
        }
        parts.add([name, horiz, vert, size].where((e) => e.isNotEmpty).join(' '));
      }
    } catch (_) {}
    final labs = <String>[];
    try {
      final ls = await lab.processImage(input);
      ls.sort((a, b) => b.confidence.compareTo(a.confidence));
      for (final l in ls.take(6)) {
        labs.add(await label(l.label));
      }
    } catch (_) {}
    await det.close();
    await lab.close();

    final col = await dominantColor(path);
    final b = StringBuffer();
    if (labs.isNotEmpty) {
      b.write(ar ? 'أرى على الأرجح: ${labs.join('، ')}. ' : 'I most likely see: ${labs.join(', ')}. ');
    }
    if (parts.isNotEmpty) {
      b.write(ar ? 'الأجسام: ${parts.join('. ')}. ' : 'Objects: ${parts.join('. ')}. ');
    }
    if (b.isEmpty) {
      return ar ? 'لم أتعرف على شيء بثقة. جرب تصوير من زاوية أخرى أو بإضاءة أفضل.' : 'I could not recognise anything with confidence. Try another angle or better light.';
    }
    b.write(ar ? 'اللون الغالب: $col. ' : 'Dominant colour: $col. ');
    b.write(ar ? 'هذا تقدير وقد يكون خاطئاً، لا تعتمد عليه وحده في الحركة.' : 'This is an estimate and may be wrong; do not rely on it alone for moving around.');
    return b.toString();
  }

  /// Looks for a named object in a photo. Returns a spoken answer.
  Future<String> find(String path, String wanted) async {
    final ar = Settings.i.ar;
    final key = normalize(wanted);
    List<String> targets = askMap[wanted.trim()] ?? askMap[key] ?? [];
    if (targets.isEmpty) {
      for (final e in askMap.entries) {
        if (key.contains(normalize(e.key))) {
          targets = e.value;
          break;
        }
      }
    }
    if (targets.isEmpty) targets = [wanted.toLowerCase()];
    final img = await _decode(path);
    final w = img.width.toDouble();
    final h = img.height.toDouble();
    final input = InputImage.fromFilePath(path);
    final det = ObjectDetector(options: ObjectDetectorOptions(mode: DetectionMode.single, classifyObjects: true, multipleObjects: true));
    final lab = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.4));
    String? where;
    try {
      final objs = await det.processImage(input);
      for (final o in objs) {
        for (final l in o.labels) {
          if (targets.any((t) => l.text.toLowerCase().contains(t))) {
            final x = o.boundingBox.center.dx / w;
            where = x < 0.36 ? (ar ? 'على اليسار' : 'on the left') : (x > 0.64 ? (ar ? 'على اليمين' : 'on the right') : (ar ? 'أمامك' : 'in front of you'));
          }
        }
      }
    } catch (_) {}
    bool inScene = false;
    try {
      final ls = await lab.processImage(input);
      inScene = ls.any((l) => targets.any((t) => l.label.toLowerCase().contains(t)));
    } catch (_) {}
    await det.close();
    await lab.close();
    if (where != null) return ar ? 'يبدو أن $wanted $where. هذا تقدير.' : 'It looks like the $wanted is $where. This is an estimate.';
    if (inScene) return ar ? 'يبدو أن $wanted موجود في الصورة لكن لا أستطيع تحديد مكانه بدقة. حرّك الهاتف ببطء وجرب مرة أخرى.' : 'The $wanted seems to be in the picture but I cannot place it. Move the phone slowly and try again.';
    return ar ? 'لم أجد $wanted في هذه الصورة. حرّك الكاميرا يميناً أو يساراً وصوّر مرة أخرى.' : 'I did not find the $wanted in this picture. Turn the camera left or right and capture again.';
  }

  Future<String> readText(String path) async {
    final rec = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final r = await rec.recognizeText(InputImage.fromFilePath(path));
      return r.text.trim();
    } catch (_) {
      return '';
    } finally {
      await rec.close();
    }
  }

  Future<List<Barcode>> barcodes(String path) async {
    final sc = BarcodeScanner();
    try {
      return await sc.processImage(InputImage.fromFilePath(path));
    } catch (_) {
      return [];
    } finally {
      await sc.close();
    }
  }

  /// Open Food Facts (free, open database, no key). Returns null when not found or offline.
  Future<String?> product(String code) async {
    try {
      final r = await http.get(Uri.parse('https://world.openfoodfacts.org/api/v2/product/$code.json?fields=product_name,product_name_ar,brands,quantity,ingredients_text,allergens_tags,expiration_date'), headers: {'User-Agent': 'BasiraAI/0.1 (accessibility app)'}).timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return null;
      final m = _json(r.body);
      if (m == null || m['status'] != 1) return null;
      final p = m['product'] as Map<String, dynamic>;
      final ar = Settings.i.ar;
      final name = (ar ? (p['product_name_ar'] ?? p['product_name']) : p['product_name'])?.toString() ?? '';
      final parts = <String>[];
      if (name.isNotEmpty) parts.add(ar ? 'المنتج: $name' : 'Product: $name');
      if ((p['brands'] ?? '').toString().isNotEmpty) parts.add(ar ? 'العلامة: ${p['brands']}' : 'Brand: ${p['brands']}');
      if ((p['quantity'] ?? '').toString().isNotEmpty) parts.add(ar ? 'الكمية: ${p['quantity']}' : 'Quantity: ${p['quantity']}');
      if ((p['ingredients_text'] ?? '').toString().isNotEmpty) parts.add(ar ? 'المكونات: ${p['ingredients_text']}' : 'Ingredients: ${p['ingredients_text']}');
      final al = (p['allergens_tags'] as List?)?.map((e) => e.toString().split(':').last).toList() ?? [];
      if (al.isNotEmpty) parts.add(ar ? 'مسببات الحساسية: ${al.join('، ')}' : 'Allergens: ${al.join(', ')}');
      return parts.isEmpty ? null : parts.join('. ');
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? _json(String s) {
    try {
      final v = jsonDecode(s);
      return v is Map<String, dynamic> ? v : null;
    } catch (_) {
      return null;
    }
  }

  /// Dominant colour of the centre of the picture, named in Arabic/English.
  Future<String> dominantColor(String path) async {
    final img = await _decode(path);
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (bd == null) return '?';
    final w = img.width, h = img.height;
    double r = 0, g = 0, b = 0;
    int n = 0;
    for (var y = (h * 0.35).toInt(); y < (h * 0.65).toInt(); y += 4) {
      for (var x = (w * 0.35).toInt(); x < (w * 0.65).toInt(); x += 4) {
        final o = (y * w + x) * 4;
        r += bd.getUint8(o);
        g += bd.getUint8(o + 1);
        b += bd.getUint8(o + 2);
        n++;
      }
    }
    if (n == 0) return '?';
    return colorName(r / n, g / n, b / n);
  }

  static String colorName(double r, double g, double b) {
    final mx = math.max(r, math.max(g, b)), mn = math.min(r, math.min(g, b));
    final v = mx / 255, d = mx - mn;
    final s = mx == 0 ? 0.0 : d / mx;
    double hue = 0;
    if (d != 0) {
      if (mx == r) {
        hue = 60 * (((g - b) / d) % 6);
      } else if (mx == g) {
        hue = 60 * (((b - r) / d) + 2);
      } else {
        hue = 60 * (((r - g) / d) + 4);
      }
    }
    if (hue < 0) hue += 360;
    final ar = Settings.i.ar;
    String c(String a, String e) => ar ? a : e;
    if (v < 0.18) return c('أسود', 'black');
    if (s < 0.14) {
      if (v > 0.85) return c('أبيض', 'white');
      if (v > 0.5) return c('رمادي فاتح', 'light gray');
      return c('رمادي', 'gray');
    }
    final light = v > 0.8 && s < 0.5;
    String base;
    if (hue < 15 || hue >= 345) {
      base = c('أحمر', 'red');
    } else if (hue < 40) {
      base = v < 0.6 ? c('بني', 'brown') : c('برتقالي', 'orange');
    } else if (hue < 65) {
      base = c('أصفر', 'yellow');
    } else if (hue < 160) {
      base = c('أخضر', 'green');
    } else if (hue < 200) {
      base = c('سماوي', 'cyan');
    } else if (hue < 255) {
      base = c('أزرق', 'blue');
    } else if (hue < 290) {
      base = c('بنفسجي', 'purple');
    } else {
      base = c('وردي', 'pink');
    }
    return light ? '${c('فاتح', 'light')} $base' : (v < 0.4 ? '${c('غامق', 'dark')} $base' : base);
  }

  /// Best-effort banknote denomination guess from printed digits. NOT an authenticity check.
  String currencyGuess(String ocr) {
    final ar = Settings.i.ar;
    final t = westernDigits(ocr);
    final nums = RegExp(r'\b(5|10|20|50|100|200)\b').allMatches(t).map((m) => int.parse(m.group(1)!)).toList();
    final hasEgp = RegExp(r'EGYPT|POUND|EGP|جنيه|مصر', caseSensitive: false).hasMatch(ocr);
    if (nums.isEmpty) {
      return ar ? 'لم أستطع قراءة رقم الفئة بوضوح. قرّب الورقة وصوّر الوجه الذي عليه الرقم بإضاءة جيدة.' : 'I could not read the denomination clearly. Hold the note closer with good light, number side facing the camera.';
    }
    final counts = <int, int>{};
    for (final n in nums) {
      counts[n] = (counts[n] ?? 0) + 1;
    }
    final best = counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    return ar
        ? 'الأرجح أنها فئة $best ${hasEgp ? 'جنيه مصري' : ''}. هذا تخمين من الأرقام المطبوعة فقط، وليس تحققاً من أصالة الورقة. تأكد من شخص تثق به.'
        : 'It is most likely a $best ${hasEgp ? 'Egyptian pound ' : ''}note. This is a guess from printed digits only, not a check that the note is genuine. Confirm with someone you trust.';
  }

  /// Finds expiry-looking dates in OCR text.
  List<String> expiryDates(String ocr) {
    final t = westernDigits(ocr);
    final out = <String>[];
    final re = RegExp(r'(?:EXP|EXPIRY|EXPIRES|BEST BEFORE|BB|USE BY|تاريخ الانتهاء|ينتهي)?[\s:.\-]*((?:\d{1,2}[\/\-.])?\d{1,2}[\/\-.]\d{2,4})', caseSensitive: false);
    for (final m in re.allMatches(t)) {
      final d = m.group(1)!;
      if (!out.contains(d)) out.add(d);
    }
    return out.take(4).toList();
  }
}

