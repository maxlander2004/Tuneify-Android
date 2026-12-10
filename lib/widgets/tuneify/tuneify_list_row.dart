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
import 'package:musify/theme/tuneify_tokens.dart';
import 'package:musify/widgets/tuneify/tuneify_cover.dart';

class TuneifyListRow extends StatelessWidget {
  const TuneifyListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.coverUrl,
    this.coverPath,
    this.coverTitle,
    this.leadingNumber,
    this.trailing,
    this.isPlaying = false,
    this.onTap,
    this.onLongPress,
  });

  final String title;
  final String? subtitle;
  final String? coverUrl;
  final String? coverPath;
  final String? coverTitle;
  final int? leadingNumber;
  final Widget? trailing;
  final bool isPlaying;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final density = TuneifyDensityScope.of(context);
    final rowHeight = density == TuneifyDensity.comfortable
        ? TuneifySizes.rowHeightComfortable
        : TuneifySizes.rowHeightCompact;
    const coverSize = TuneifySizes.coverMd;
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: SizedBox(
        height: rowHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: TuneifySpacing.lg),
          child: Row(
            children: [
              if (leadingNumber != null) ...[
                SizedBox(
                  width: 28,
                  child: Center(
                    child: isPlaying
                        ? _EqualiserBars(color: colorScheme.primary)
                        : Text(
                            '$leadingNumber',
                            style: TextStyle(
                              fontSize: TuneifySizes.subtitleSize,
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: TuneifySpacing.sm),
              ],
              TuneifyCover(
                size: coverSize,
                imageUrl: coverUrl,
                imagePath: coverPath,
                title: coverTitle ?? title,
                borderRadius: TuneifyRadii.sm,
              ),
              const SizedBox(width: TuneifySpacing.md),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: TuneifySizes.titleSize,
                        fontWeight: FontWeight.w600,
                        color: isPlaying
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: TuneifySizes.subtitleSize,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: TuneifySpacing.sm),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EqualiserBars extends StatefulWidget {
  const _EqualiserBars({required this.color});
  final Color color;

  @override
  State<_EqualiserBars> createState() => _EqualiserBarsState();
}

class _EqualiserBarsState extends State<_EqualiserBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: TuneifyMotion.medium,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 18,
      height: 16,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _bar(widget.color, 0.4 + 0.6 * t),
              _bar(widget.color, 0.7 - 0.3 * t),
              _bar(widget.color, 0.5 + 0.5 * (1 - t)),
            ],
          );
        },
      ),
    );
  }

  Widget _bar(Color color, double factor) {
    return Container(
      width: 3,
      height: 16 * factor.clamp(0.2, 1.0),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
