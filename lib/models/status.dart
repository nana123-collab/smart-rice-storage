import 'package:flutter/material.dart';

enum Level { none, ok, warn, bad }

extension LevelColor on Level {
  Color get color => switch (this) {
        Level.ok => const Color(0xFF2E8B57),
        Level.warn => const Color(0xFFC77700),
        Level.bad => const Color(0xFFD32F2F),
        Level.none => const Color(0xFF8A9488),
      };
}

(Level, String) tempStatus(double? t) {
  if (t == null) return (Level.none, 'Menunggu data');
  if (t <= 30) return (Level.ok, 'Normal');
  if (t <= 35) return (Level.warn, 'Agak hangat');
  return (Level.bad, 'Terlalu panas');
}

(Level, String) humidityStatus(double? h, double max) {
  if (h == null) return (Level.none, 'Menunggu data');
  if (h > max) return (Level.bad, 'Terlalu lembap');
  if (h > max - 5) return (Level.warn, 'Mendekati batas');
  return (Level.ok, 'Aman');
}

(Level, String) weightStatus(double? w, double min) {
  if (w == null) return (Level.none, 'Menunggu data');
  if (w <= 50) return (Level.bad, 'Habis');
  if (w < min) return (Level.warn, 'Menipis');
  return (Level.ok, 'Cukup');
}
