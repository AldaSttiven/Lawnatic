import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Rampa de caracteres de menos a más "denso".
const _ramp = ' .:-=+*#%@';

/// Columnas y filas del dibujo. Un carácter monoespaciado mide ~0.6 de ancho
/// por 1 de alto, así que 14x8 queda casi cuadrado.
const _cols = 14;
const _rows = 8;

class _Cell {
  final String char;
  final Color color;
  const _Cell(this.char, this.color);
}

/// Caché por paquete: el ícono se convierte una sola vez.
final Map<String, Future<List<List<_Cell>>>> _cache = {};

Future<List<List<_Cell>>> _toAscii(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png, targetWidth: _cols, targetHeight: _rows);
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  frame.image.dispose();
  codec.dispose();
  if (data == null) return [];

  final rows = <List<_Cell>>[];
  for (var y = 0; y < _rows; y++) {
    final row = <_Cell>[];
    for (var x = 0; x < _cols; x++) {
      final i = (y * _cols + x) * 4;
      final r = data.getUint8(i), g = data.getUint8(i + 1), b = data.getUint8(i + 2);
      final a = data.getUint8(i + 3) / 255.0;
      // Brillo percibido, ponderado por la transparencia.
      final lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0;
      final v = (lum * a).clamp(0.0, 1.0);
      final idx = a < 0.1 ? 0 : (v * (_ramp.length - 1)).round().clamp(1, _ramp.length - 1);
      // Píxeles oscuros se aclaran un poco para que se vean sobre fondo negro.
      final color = Color.fromARGB(255, r < 60 ? 90 : r, g < 60 ? 90 : g, b < 60 ? 90 : b);
      row.add(_Cell(_ramp[idx], color));
    }
    rows.add(row);
  }
  return rows;
}

class AsciiIcon extends StatelessWidget {
  final String cacheKey;
  final Uint8List? png;

  const AsciiIcon({super.key, required this.cacheKey, required this.png});

  @override
  Widget build(BuildContext context) {
    if (png == null) return const _Fallback();
    final future = _cache.putIfAbsent(cacheKey, () => _toAscii(png!));
    return FutureBuilder<List<List<_Cell>>>(
      future: future,
      builder: (_, snap) {
        final cells = snap.data;
        if (cells == null || cells.isEmpty) return const _Fallback();
        final spans = <TextSpan>[];
        for (var y = 0; y < cells.length; y++) {
          for (final c in cells[y]) {
            spans.add(TextSpan(text: c.char, style: TextStyle(color: c.color)));
          }
          if (y < cells.length - 1) spans.add(const TextSpan(text: '\n'));
        }
        return FittedBox(
          child: Text.rich(
            TextSpan(children: spans),
            style: const TextStyle(
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
              fontSize: 10,
              height: 1.0,
              letterSpacing: 0,
            ),
          ),
        );
      },
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback();

  @override
  Widget build(BuildContext context) => const FittedBox(
        child: Text('[?]', style: TextStyle(fontFamily: 'monospace', color: Colors.tealAccent)),
      );
}
