import 'package:flutter/material.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.minWeight = 23.5,
    this.maxHumidity = 70,
    this.targetWeight = 400,
    this.autoMode = true,
    this.notifications = true,
  });

  final ThemeMode themeMode;
  final double minWeight;
  final double maxHumidity;
  final double targetWeight;
  final bool autoMode;
  final bool notifications;

  AppSettings copyWith({
    ThemeMode? themeMode,
    double? minWeight,
    double? maxHumidity,
    double? targetWeight,
    bool? autoMode,
    bool? notifications,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        minWeight: minWeight ?? this.minWeight,
        maxHumidity: maxHumidity ?? this.maxHumidity,
        targetWeight: targetWeight ?? this.targetWeight,
        autoMode: autoMode ?? this.autoMode,
        notifications: notifications ?? this.notifications,
      );
}
