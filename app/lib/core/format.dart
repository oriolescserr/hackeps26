/// 4.8 → "4,8"
String formataMm(double mm) => mm.toStringAsFixed(1).replaceAll('.', ',');
