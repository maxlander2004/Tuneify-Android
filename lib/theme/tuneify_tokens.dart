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

import 'package:hive_ce/hive_ce.dart';
import 'package:material_ui/material_ui.dart';

enum TuneifyDensity { compact, comfortable }

TuneifyDensity _readDensity() {
  final raw = Hive.box('settings')
      .get('tuneifyDensity', defaultValue: 'compact');
  return raw == 'comfortable'
      ? TuneifyDensity.comfortable
      : TuneifyDensity.compact;
}

final ValueNotifier<TuneifyDensity> densityNotifier =
    ValueNotifier<TuneifyDensity>(_readDensity());

void setTuneifyDensity(TuneifyDensity value) {
  densityNotifier.value = value;
  Hive.box('settings').put('tuneifyDensity', value.name);
}

class TuneifySpacing {
  const TuneifySpacing._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
}

class TuneifyRadii {
  const TuneifyRadii._();
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

class TuneifySizes {
  const TuneifySizes._();
  static const double rowHeightCompact = 56;
  static const double rowHeightComfortable = 64;
  static const double coverSm = 40;
  static const double coverMd = 48;
  static const double coverLg = 52;
  static const double chipHeight = 32;
  static const double iconSm = 20;
  static const double iconMd = 22;
  static const double tapTarget = 40;
  static const double primaryAction = 48;
  static const double screenPadding = 16;
  static const double sectionGap = 18;
  static const double sectionTitle = 19;
  static const double titleSize = 15.5;
  static const double subtitleSize = 12.5;
}

class TuneifyMotion {
  const TuneifyMotion._();
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Curve standard = Curves.easeInOutCubic;
  static const Curve emphasized = Curves.easeOutCubic;
}

class TuneifyDensityScope
    extends InheritedNotifier<ValueNotifier<TuneifyDensity>> {
  const TuneifyDensityScope({
    super.key,
    required super.notifier,
    required super.child,
  });

  static TuneifyDensity of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<TuneifyDensityScope>();
    return scope?.notifier?.value ?? TuneifyDensity.compact;
  }
}
