import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide user preferences (stored locally only).
class Settings extends ChangeNotifier {
  Settings._();
  static final Settings i = Settings._();
  late SharedPreferences _p;

  bool ar = true;
  double rate = 0.5;
  double volume = 1.0;
  double pitch = 1.0;
  bool haptics = true;
  bool highContrast = false;
  bool speakByApp = true;
  bool autoListen = false;
  double textScale = 1.0;
  String assistantName = 'بصيرة';
  List<String> contacts = []; // "name|phone"

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    ar = _p.getBool('ar') ?? true;
    rate = _p.getDouble('rate') ?? 0.5;
    volume = _p.getDouble('volume') ?? 1.0;
    pitch = _p.getDouble('pitch') ?? 1.0;
    haptics = _p.getBool('haptics') ?? true;
    highContrast = _p.getBool('hc') ?? false;
    speakByApp = _p.getBool('speak') ?? true;
    autoListen = _p.getBool('autolisten') ?? false;
    textScale = _p.getDouble('scale') ?? 1.0;
    assistantName = _p.getString('aname') ?? 'بصيرة';
    contacts = _p.getStringList('contacts') ?? [];
  }

  Future<void> save() async {
    await _p.setBool('ar', ar);
    await _p.setDouble('rate', rate);
    await _p.setDouble('volume', volume);
    await _p.setDouble('pitch', pitch);
    await _p.setBool('haptics', haptics);
    await _p.setBool('hc', highContrast);
    await _p.setBool('speak', speakByApp);
    await _p.setBool('autolisten', autoListen);
    await _p.setDouble('scale', textScale);
    await _p.setString('aname', assistantName);
    await _p.setStringList('contacts', contacts);
    notifyListeners();
  }
}

/// Pick Arabic or English text according to the current language.
String tr(String ar, String en) => Settings.i.ar ? ar : en;
