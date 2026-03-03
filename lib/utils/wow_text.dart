import 'package:flutter/material.dart';

/// Parser de códigos de texto de WoW.
///
/// Formatos soportados:
///   |cAARRGGBB  — inicio de color (8 hex chars: alpha + RGB)
///   |r          — reset al color base
///   |H...|h[texto visible]|h  — hipervínculo (muestra "texto visible")
///   |T...|t     — icono de textura (eliminado)
///   |A...|a     — atlas (eliminado)
///   ||          — pipe literal
///   |n          — nueva línea
class WowText {
  WowText._();

  /// Devuelve una lista de [TextSpan] con los colores WoW aplicados.
  /// El [baseColor] se usa para el texto sin código de color.
  static List<TextSpan> parse(
    String raw, {
    required Color baseColor,
    double fontSize = 13,
    FontStyle fontStyle = FontStyle.normal,
    double height = 1.4,
  }) {
    if (raw.isEmpty) return [];

    final spans = <TextSpan>[];
    final colorStack = <Color>[];
    final buffer = StringBuffer();

    Color current() => colorStack.isNotEmpty ? colorStack.last : baseColor;

    void flush() {
      if (buffer.isNotEmpty) {
        spans.add(TextSpan(
          text: buffer.toString(),
          style: TextStyle(
            color: current(),
            fontSize: fontSize,
            fontStyle: fontStyle,
            height: height,
          ),
        ));
        buffer.clear();
      }
    }

    int i = 0;
    while (i < raw.length) {
      if (raw[i] != '|') {
        buffer.write(raw[i]);
        i++;
        continue;
      }

      // '|' encontrado
      if (i + 1 >= raw.length) {
        buffer.write('|');
        i++;
        continue;
      }

      final next = raw[i + 1];

      switch (next) {
        // ── Pipe literal ─────────────────────────────────────────────────────
        case '|':
          buffer.write('|');
          i += 2;

        // ── Color start: |cAARRGGBB ──────────────────────────────────────────
        case 'c':
        case 'C':
          if (i + 10 <= raw.length) {
            final hex = raw.substring(i + 2, i + 10);
            if (_isHex8(hex)) {
              flush();
              final r = int.parse(hex.substring(2, 4), radix: 16);
              final g = int.parse(hex.substring(4, 6), radix: 16);
              final b = int.parse(hex.substring(6, 8), radix: 16);
              colorStack.add(Color.fromARGB(255, r, g, b));
              i += 10;
              break;
            }
          }
          buffer.write('|');
          i++;

        // ── Color reset: |r ──────────────────────────────────────────────────
        case 'r':
        case 'R':
          flush();
          if (colorStack.isNotEmpty) colorStack.removeLast();
          i += 2;

        // ── Hipervínculo: |H<datos>|h<texto visible>|h ───────────────────────
        case 'H':
          final firstPipe = raw.indexOf('|h', i + 2);
          if (firstPipe == -1) {
            buffer.write('|');
            i++;
            break;
          }
          final secondPipe = raw.indexOf('|h', firstPipe + 2);
          if (secondPipe == -1) {
            buffer.write('|');
            i++;
            break;
          }
          flush();
          final visible = raw.substring(firstPipe + 2, secondPipe);
          if (visible.isNotEmpty) {
            spans.add(TextSpan(
              text: visible,
              style: TextStyle(
                color: const Color(0xFFABD0FF),
                fontSize: fontSize,
                fontStyle: fontStyle,
                height: height,
              ),
            ));
          }
          i = secondPipe + 2;

        // ── Cierre de hipervínculo huérfano: |h ──────────────────────────────
        case 'h':
          i += 2; // ignorar

        // ── Textura: |T...|t ─────────────────────────────────────────────────
        case 'T':
        case 't':
          final tEnd = raw.indexOf('|t', i + 2);
          if (tEnd != -1) {
            i = tEnd + 2;
          } else {
            buffer.write('|');
            i++;
          }

        // ── Atlas: |A...|a ───────────────────────────────────────────────────
        case 'A':
        case 'a':
          final aEnd = raw.indexOf('|a', i + 2);
          if (aEnd != -1) {
            i = aEnd + 2;
          } else {
            buffer.write('|');
            i++;
          }

        // ── Nueva línea: |n ──────────────────────────────────────────────────
        case 'n':
        case 'N':
          buffer.write('\n');
          i += 2;

        // ── Código desconocido: tratar '|' como literal ───────────────────────
        default:
          buffer.write('|');
          i++;
      }
    }

    flush();
    return spans;
  }

  /// Elimina todos los códigos WoW y devuelve texto plano.
  /// Útil para previews (lista de susurros, notificaciones, etc.)
  static String strip(String raw) {
    if (raw.isEmpty || !raw.contains('|')) return raw;
    return parse(raw, baseColor: Colors.white)
        .map((s) => s.text ?? '')
        .join();
  }

  static bool _isHex8(String s) =>
      s.length == 8 && RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(s);
}
