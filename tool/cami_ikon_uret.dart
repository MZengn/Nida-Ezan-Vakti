import 'dart:io';

// 24x24 kompakt cami içinde yakın ve kalın iki haneli rakamlar (her biri ~7.2 x 8.8)
const Map<String, List<String>> _rakamKutulari = {
  '0': [
    'M0.0,0.0 L7.2,0.0 L7.2,8.8 L0.0,8.8 Z',
    'M2.3,2.3 L2.3,6.5 L4.9,6.5 L4.9,2.3 Z',
  ],
  '1': [
    'M2.0,0.0 L5.4,0.0 L5.4,8.8 L2.0,8.8 Z',
    'M0.3,0.0 L2.0,0.0 L2.0,2.2 L0.3,2.2 Z',
  ],
  '2': [
    'M0.0,0.0 L7.2,0.0 L7.2,4.8 L2.2,4.8 L2.2,6.6 L7.2,6.6 L7.2,8.8 L0.0,8.8 L0.0,2.8 L5.0,2.8 L5.0,2.2 L0.0,2.2 Z',
  ],
  '3': [
    'M0.0,0.0 L7.2,0.0 L7.2,8.8 L0.0,8.8 L0.0,6.6 L5.0,6.6 L5.0,5.3 L1.8,5.3 L1.8,3.4 L5.0,3.4 L5.0,2.2 L0.0,2.2 Z',
  ],
  '4': [
    'M0.0,0.0 L2.3,0.0 L2.3,3.4 L4.9,3.4 L4.9,0.0 L7.2,0.0 L7.2,8.8 L4.9,8.8 L4.9,5.5 L0.0,5.5 Z',
  ],
  '5': [
    'M0.0,0.0 L7.2,0.0 L7.2,2.2 L2.2,2.2 L2.2,3.4 L7.2,3.4 L7.2,8.8 L0.0,8.8 L0.0,6.6 L5.0,6.6 L5.0,5.5 L0.0,5.5 Z',
  ],
  '6': [
    'M0.0,0.0 L7.2,0.0 L7.2,2.2 L2.2,2.2 L2.2,3.4 L7.2,3.4 L7.2,8.8 L0.0,8.8 Z',
    'M2.3,5.5 L2.3,6.6 L4.9,6.6 L4.9,5.5 Z',
  ],
  '7': [
    'M0.0,0.0 L7.2,0.0 L7.2,8.8 L4.9,8.8 L4.9,2.2 L0.0,2.2 Z',
  ],
  '8': [
    'M0.0,0.0 L7.2,0.0 L7.2,8.8 L0.0,8.8 Z',
    'M2.3,2.1 L2.3,3.5 L4.9,3.5 L4.9,2.1 Z',
    'M2.3,5.3 L2.3,6.7 L4.9,6.7 L4.9,5.3 Z',
  ],
  '9': [
    'M0.0,0.0 L7.2,0.0 L7.2,8.8 L0.0,8.8 L0.0,6.6 L5.0,6.6 L5.0,5.5 L0.0,5.5 Z',
    'M2.3,2.1 L2.3,3.5 L4.9,3.5 L4.9,2.1 Z',
  ],
};

String _kutuKaydir(String kutuPath, double dx, double dy) {
  return kutuPath.replaceAllMapped(
    RegExp(r'([ML])(-?\d+(?:\.\d+)?),(-?\d+(?:\.\d+)?)'),
    (match) {
      final cmd = match.group(1)!;
      final x = (double.parse(match.group(2)!) + dx).toStringAsFixed(1);
      final y = (double.parse(match.group(3)!) + dy).toStringAsFixed(1);
      return '$cmd$x,$y';
    },
  );
}

String _ikiHaneOymaYolu(String ikiHane) {
  final solKutular = _rakamKutulari[ikiHane[0]] ?? _rakamKutulari['0']!;
  final sagKutular = _rakamKutulari[ikiHane[1]] ?? _rakamKutulari['0']!;

  // Kompakt 24x24 cami gövdesinde yan yana yakın ve kalın iki hane
  final sol = solKutular.map((k) => _kutuKaydir(k, 4.0, 11.4)).join(' ');
  final sag = sagKutular.map((k) => _kutuKaydir(k, 12.8, 11.4)).join(' ');
  return '$sol $sag';
}

void main() {
  final dir = Directory('android/app/src/main/res/drawable');
  if (!dir.existsSync()) {
    dir.createSync(recursive: true);
  }

  // Kompakt 24x24 cami silüeti + içinden oyulmuş kalın sayaç rakamları
  const camiGovde =
      'M0.6,20.6 L2.2,20.6 L2.2,7.6 L3.1,4.0 L4.0,7.6 L4.0,9.8 '
      'C6.2,5.8 9.4,4.4 12.0,4.4 C14.6,4.4 17.8,5.8 20.0,9.8 '
      'L20.0,7.6 L20.9,4.0 L21.8,7.6 L21.8,20.6 L23.4,20.6 L23.4,22.0 L0.6,22.0 Z '
      'M11.6,4.4 L11.6,1.2 L12.4,1.2 L12.4,4.4 Z';

  for (int i = 0; i < 60; i++) {
    final ikiHane = i.toString().padLeft(2, '0');
    final oyma = _ikiHaneOymaYolu(ikiHane);
    final birlesikYol = '$camiGovde $oyma';

    final sb = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="utf-8"?>')
      ..writeln('<vector xmlns:android="http://schemas.android.com/apk/res/android"')
      ..writeln('    android:width="24dp"')
      ..writeln('    android:height="24dp"')
      ..writeln('    android:viewportWidth="24"')
      ..writeln('    android:viewportHeight="24">')
      ..writeln('    <path')
      ..writeln('        android:fillColor="#FFFFFF"')
      ..writeln('        android:fillType="evenOdd"')
      ..writeln('        android:pathData="$birlesikYol" />')
      ..writeln('</vector>');

    File('${dir.path}/ic_cami_$ikiHane.xml').writeAsStringSync(sb.toString());
  }

  stdout.writeln('ic_cami_00 .. ic_cami_59 24x24 kompakt ve net rakamlarla uretildi.');
}