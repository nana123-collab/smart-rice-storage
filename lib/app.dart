import 'package:flutter/material.dart';
import 'app_controller.dart';
import 'screens/home_shell.dart';
import 'screens/login_page.dart';
import 'theme/app_theme.dart';

class SmartRiceApp extends StatelessWidget {
  const SmartRiceApp({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => MaterialApp(
          title: 'Smart Rice Storage',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.settings.themeMode,
          home: controller.loggedIn ? HomeShell(controller: controller) : LoginPage(controller: controller),
        ),
      );
}
