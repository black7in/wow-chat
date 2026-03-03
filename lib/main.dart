import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'theme/wow_colors.dart';

void main() {
  runApp(const WowChatApp());
}

class WowChatApp extends StatelessWidget {
  const WowChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WoW Chat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: WowColors.bg,
        colorScheme: const ColorScheme.dark(
          primary: WowColors.primary,
          surface: WowColors.surface,
        ),
      ),
      home: const LoginScreen(),
    );
  }
}
