 import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'feature/game/presentation/controllers/game_controller.dart';
import 'feature/game/presentation/screens/game_screen.dart';
import 'feature/game/presentation/screens/home_screen.dart';

void main() {
  runApp(const DarkFlagApp());
}

/// Root application widget.
class DarkFlagApp extends StatelessWidget {
  const DarkFlagApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: '军旗暗战',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFC62828),
          secondary: Color(0xFFFFD700),
          surface: Color(0xFF1A0A00),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Color(0xFF2A1500),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFFFFD700),
          ),
        ),
      ),
      initialRoute: '/home',
      getPages: [
        GetPage(name: '/home', page: () => const HomeScreen()),
        GetPage(name: '/game', page: () => const GameScreen()),
      ],
      initialBinding: BindingsBuilder(() {
        Get.put(GameController());
      }),
    );
  }
}
