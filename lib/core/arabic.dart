/// Normalises Arabic/English text so voice commands match loosely.
String normalize(String s, {bool keepMath = false}) {
  var t = s.toLowerCase().trim();
  t = t.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), ''); // tashkeel, tatweel
  t = t.replaceAll(RegExp('[إأآٱ]'), 'ا');
  t = t.replaceAll('ى', 'ي');
  t = t.replaceAll('ة', 'ه');
  t = t.replaceAll('ؤ', 'و').replaceAll('ئ', 'ي');
  t = t.replaceAll(keepMath ? RegExp(r'[^\u0600-\u06FFa-z0-9 +\-*/^%().]') : RegExp(r'[^\u0600-\u06FFa-z0-9 ]'), ' ');
  t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t;
}

/// Converts Arabic-Indic digits to Western digits.
String westernDigits(String s) {
  const a = '٠١٢٣٤٥٦٧٨٩';
  var out = s;
  for (var i = 0; i < 10; i++) {
    out = out.replaceAll(a[i], '$i');
  }
  return out;
}
