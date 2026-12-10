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

import 'package:material_ui/material_ui.dart';

class ArtworkGradient extends StatelessWidget {
  const ArtworkGradient({
    super.key,
    required this.child,
    this.songId,
    this.color,
    this.opacity = 0.35,
  });

  final Widget child;
  final String? songId;
  final Color? color;
  final double opacity;

  static final Map<String, Color> _cache = <String, Color>{};

  static Color? cachedColor(String? songId) =>
      songId == null ? null : _cache[songId];

  static void cacheColor(String songId, Color color) {
    _cache[songId] = color;
  }

  @override
  Widget build(BuildContext context) {
    final resolved = (songId != null && color != null)
        ? (_cache[songId!] = color!)
        : color;
    final tint = resolved ?? Theme.of(context).colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            tint.withValues(alpha: opacity),
            Colors.transparent,
          ],
        ),
      ),
      child: child,
    );
  }
}
