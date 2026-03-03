import 'package:flutter/material.dart';

class WowColors {
  WowColors._();

  static const bg = Color(0xFF0D0D0D);
  static const surface = Color(0xFF1A1A1A);
  static const border = Color(0xFF2A2A2A);
  static const primary = Color(0xFFF5C000);
  static const textMuted = Color(0xFF6A6A6A);
  static const errorBg = Color(0xFF1A0000);
  static const errorBorder = Color(0xFF8B0000);
  static const errorText = Color(0xFFFF6B6B);

  static Color classColor(int classId) {
    const colors = {
      1: Color(0xFFC79C6E),  // Warrior
      2: Color(0xFFF58CBA),  // Paladin
      3: Color(0xFFABD473),  // Hunter
      4: Color(0xFFFFF569),  // Rogue
      5: Color(0xFFFFFFFF),  // Priest
      6: Color(0xFFC41F3B),  // Death Knight
      7: Color(0xFF0070DE),  // Shaman
      8: Color(0xFF69CCF0),  // Mage
      9: Color(0xFF9482C9),  // Warlock
      11: Color(0xFFFF7D0A), // Druid
    };
    return colors[classId] ?? const Color(0xFFFFFFFF);
  }
}
