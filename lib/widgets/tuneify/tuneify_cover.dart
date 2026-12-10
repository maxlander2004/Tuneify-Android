/*
 *     Copyright (C) 2026 Valeri Gokadze
 *
 *     Musify is free software: you can redistribute it and/or modify
 *     it under the terms of the GNU General Public License as published by
 *     the Free Software Foundation, either version 3 of the License, or
 *     (at your option) any later version.
 *
 *     Musify is distributed in the hope that it will be useful,
 *     but WITHOUT ANY WARRANTY; without even the implied warranty of
 *     MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *     GNU General Public License for more details.
 *
 *     You should have received a copy of the GNU General Public License
 *     along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/theme/tuneify_tokens.dart';

class TuneifyCover extends StatelessWidget {
  const TuneifyCover({
    super.key,
    required this.size,
    this.imageUrl,
    this.imagePath,
    this.title,
    this.circular = false,
    this.borderRadius,
    this.icon = Icons.music_note_rounded,
  });

  final double size;
  final String? imageUrl;
  final String? imagePath;
  final String? title;
  final bool circular;
  final double? borderRadius;
  final IconData icon;

  double get _radius =>
      borderRadius ?? (circular ? size / 2 : TuneifyRadii.sm);

  @override
  Widget build(BuildContext context) {
    final radius = _radius;
    Widget child;
    if (imagePath != null && imagePath!.isNotEmpty) {
      child = Image.file(
        File(imagePath!),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      child = CachedNetworkImage(
        imageUrl: imageUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, __) => _fallback(),
        errorWidget: (_, __, ___) => _fallback(),
      );
    } else {
      child = _fallback();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: size, height: size, child: child),
    );
  }

  Widget _fallback() {
    const pairs = <List<Color>>[
      [Color(0xFF1F2937), Color(0xFF0B0F14)],
      [Color(0xFF14532D), Color(0xFF052E16)],
      [Color(0xFF1E3A5F), Color(0xFF0B1A2E)],
      [Color(0xFF3B1F4A), Color(0xFF1A0E24)],
      [Color(0xFF4A2A1F), Color(0xFF1F110A)],
    ];
    final pair = pairs[(title ?? '').hashCode.abs() % pairs.length];
    final c1 = pair[0];
    final c2 = pair[1];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c1, c2],
        ),
      ),
      child: Center(
        child: Icon(
          icon,
          size: size * 0.4,
          color: Colors.white.withValues(alpha: 0.85),
        ),
      ),
    );
  }
}
