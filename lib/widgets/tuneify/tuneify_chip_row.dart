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

class TuneifyChipRow extends StatelessWidget {
  const TuneifyChipRow({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.multi = false,
    this.padding = const EdgeInsets.symmetric(horizontal: TuneifySpacing.lg),
  });

  final List<String> labels;
  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;
  final bool multi;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: TuneifySizes.chipHeight + 8,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: TuneifySpacing.sm),
        itemBuilder: (context, index) {
          final isSelected = selected.contains(index);
          return FilterChip(
            selected: isSelected,
            showCheckmark: false,
            label: Text(labels[index]),
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected
                  ? colorScheme.onPrimary
                  : colorScheme.onSurfaceVariant,
            ),
            backgroundColor: colorScheme.surfaceContainerHigh,
            selectedColor: colorScheme.primary,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(TuneifyRadii.pill),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onSelected: (_) {
              final next = Set<int>.from(selected);
              if (multi) {
                if (isSelected) {
                  next.remove(index);
                } else {
                  next.add(index);
                }
              } else {
                next
                  ..clear()
                  ..add(index);
              }
              onChanged(next);
            },
          );
        },
      ),
    );
  }
}
