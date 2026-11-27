/// Offline unit conversion (length, mass, volume, temperature, speed).
class UnitDef {
  const UnitDef(this.key, this.ar, this.en, this.group, this.toBase);
  final String key, ar, en, group;
  final double toBase;
}

const units = <UnitDef>[
  UnitDef('m', 'متر', 'meter', 'len', 1),
  UnitDef('km', 'كيلومتر', 'kilometer', 'len', 1000),
  UnitDef('cm', 'سنتيمتر', 'centimeter', 'len', 0.01),
  UnitDef('mm', 'مليمتر', 'millimeter', 'len', 0.001),
  UnitDef('mi', 'ميل', 'mile', 'len', 1609.344),
  UnitDef('ft', 'قدم', 'foot', 'len', 0.3048),
  UnitDef('in', 'بوصة', 'inch', 'len', 0.0254),
  UnitDef('kg', 'كيلوجرام', 'kilogram', 'mass', 1),
  UnitDef('g', 'جرام', 'gram', 'mass', 0.001),
  UnitDef('lb', 'رطل', 'pound', 'mass', 0.45359237),
  UnitDef('oz', 'أونصة', 'ounce', 'mass', 0.028349523125),
  UnitDef('l', 'لتر', 'liter', 'vol', 1),
  UnitDef('ml', 'مليلتر', 'milliliter', 'vol', 0.001),
  UnitDef('gal', 'جالون', 'gallon (US)', 'vol', 3.785411784),
  UnitDef('kmh', 'كم/ساعة', 'km/h', 'spd', 1),
  UnitDef('mph', 'ميل/ساعة', 'mph', 'spd', 1.609344),
  UnitDef('c', 'مئوية', 'Celsius', 'temp', 1),
  UnitDef('f', 'فهرنهايت', 'Fahrenheit', 'temp', 1),
];

double? convert(double v, UnitDef from, UnitDef to) {
  if (from.group != to.group) return null;
  if (from.group == 'temp') {
    if (from.key == to.key) return v;
    return from.key == 'c' ? v * 9 / 5 + 32 : (v - 32) * 5 / 9;
  }
  return v * from.toBase / to.toBase;
}
