import 'package:flutter/material.dart';
import 'package:yhwh/classes/ColorPalette.dart';

Map<String, ColorPalette> themes = {
  "Blanco": ColorPalette(
    brightness: Brightness.light,
    background: const Color(0xffFBFBFD), // Blanco porcelana cálida (Apple editorial / cero deslumbramiento)
    foreground: const Color(0xff18181B), // Negro tinta azabache profundo
    verseText: const Color(0xff27272A),   // Zinc 800 alta legibilidad
    verseNumber: const Color(0xff71717A), // Zinc 500 elegante
    wordsOfJesus: const Color(0xffB91C1C), // Rubí refinado
    wordsOfJesusHighlighted: const Color(0xffDC2626),
    referenceText: const Color(0xffD97706), // Ámbar dorado cálido
    referenceTextHighlighted: const Color(0xffD97706),
    highlights: [
      const Color(0x2EE0533C), // 0: Coral suave
      const Color(0x30F29938), // 1: Ámbar cálido
      const Color(0x2E1EC4DF), // 2: Turquesa
      const Color(0x2B3B82F6), // 3: Azul cielo
      const Color(0x2CE24C94), // 4: Rosa frambuesa
      const Color(0x3AEAC535), // 5: Amarillo mantequilla
      const Color(0x2E34C77B), // 6: Verde menta / salvia
      const Color(0x2E9B72F2), // 7: Lavanda pastel
      const Color(0x34F48FB1), // 8: Rosa palo (Blush)
      const Color(0x34F7A072), // 9: Melocotón pastel
      const Color(0x2B7FA824), // 10: Verde oliva / pistacho suave
      const Color(0x2EB85CD6), // 11: Malva suave
    ],
  ),
  "Negro": ColorPalette(
    brightness: Brightness.dark,
    background: const Color(0xff212529),
    foreground: const Color(0xffdee2e6),
    verseText: const Color(0xffdee2e6),
    verseNumber: const Color.fromARGB(255, 152, 154, 156),
    wordsOfJesus: const Color.fromARGB(255, 248, 147, 156),
    wordsOfJesusHighlighted: const Color.fromARGB(255, 248, 189, 193),
    referenceText: const Color(0xffe5c064),
    referenceTextHighlighted: const Color.fromARGB(255, 221, 196, 131),
    highlights: [
      const Color(0x3DF06A54), // 0: Coral luminoso
      const Color(0x3DF5A84B), // 1: Ámbar cálido
      const Color(0x3D3CD5EE), // 2: Turquesa
      const Color(0x3D60A5FA), // 3: Azul cielo luminoso
      const Color(0x3DF068AA), // 4: Rosa frambuesa
      const Color(0x3DF2D14B), // 5: Amarillo mantequilla
      const Color(0x3D4CD98E), // 6: Verde menta / salvia
      const Color(0x3DB291F8), // 7: Lavanda pastel
      const Color(0x3DF7A1BF), // 8: Rosa palo (Blush)
      const Color(0x3DF9B28B), // 9: Melocotón pastel
      const Color(0x3D9AD03E), // 10: Verde oliva / pistacho suave
      const Color(0x3DCD7CE8), // 11: Malva suave
    ],
  ),
  "OLED": ColorPalette(
    brightness: Brightness.dark,
    background: const Color(0xff000000), // Negro puro para ahorrar batería
    foreground: const Color(0xffcccccc),
    verseText: const Color(0xffcccccc),
    verseNumber: const Color.fromARGB(255, 145, 145, 145),
    wordsOfJesus: const Color(0xFFF8939C),
    wordsOfJesusHighlighted: const Color(0xFFF7ABB0),
    referenceText: const Color(0xffe5c064),
    referenceTextHighlighted: const Color(0xffe5c064),
    highlights: [
      const Color(0x47F4745E), // 0: Coral luminoso
      const Color(0x47F7B259), // 1: Ámbar cálido
      const Color(0x474CDDF5), // 2: Turquesa
      const Color(0x476EB0FF), // 3: Azul cielo luminoso
      const Color(0x47F574B4), // 4: Rosa frambuesa
      const Color(0x47F7D85C), // 5: Amarillo mantequilla
      const Color(0x475CE39C), // 6: Verde menta / salvia
      const Color(0x47BC9EFF), // 7: Lavanda pastel
      const Color(0x47FAACC8), // 8: Rosa palo (Blush)
      const Color(0x47FCBC97), // 9: Melocotón pastel
      const Color(0x47A6DC4C), // 10: Verde oliva / pistacho suave
      const Color(0x47D78CF0), // 11: Malva suave
    ],
  )
};