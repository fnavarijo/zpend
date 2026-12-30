import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/spacing.dart';

/// How many categories get their own slice; the rest are grouped as "Other".
const maxRankedCategories = 5;

/// One slice of the donut. The slice without a [rank] is "Other".
typedef DonutSlice = ({int? rank, String label, int amount, int percent});

/// Slices run clockwise from the top, in list order. Each shares its shade with
/// its [RankMarker], and its number too when there is room, so colour is never
/// the only cue.
class CategoryDonut extends StatelessWidget {
  const CategoryDonut({super.key, required this.slices});

  final List<DonutSlice> slices;

  static const double _holeRadius = 52;
  static const double _ringWidth = 40;

  /// Smaller slices have no room for their number at the largest text size.
  static const _minNumberedPercent = 6;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      container: true,
      image: true,
      label: 'Spending by category: ${[for (final s in slices) '${s.label} ${s.percent}%'].join(', ')}',
      child: SizedBox(
        height: 2 * (_holeRadius + _ringWidth),
        child: PieChart(
          duration: _reducesMotion(context) ? Duration.zero : Durations.medium2,
          curve: Easing.standard,
          PieChartData(
            startDegreeOffset: -90,
            centerSpaceRadius: _holeRadius,
            sectionsSpace: 2,
            pieTouchData: PieTouchData(enabled: false),
            sections: [
              for (final slice in slices)
                PieChartSectionData(
                  value: slice.amount.toDouble(),
                  radius: _ringWidth,
                  color: rankColor(scheme, slice.rank),
                  title: '${slice.rank ?? ''}',
                  showTitle: slice.percent >= _minNumberedPercent,
                  titleStyle: theme.textTheme.labelLarge?.copyWith(color: scheme.surface),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// iOS reports its setting separately, and [MediaQuery] leaves it out.
  bool _reducesMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;
}

/// Ties a row of the list to its slice of the donut. Screen readers skip it,
/// because the donut's label already names every slice.
class RankMarker extends StatelessWidget {
  const RankMarker(this.rank, {super.key});

  final int? rank;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExcludeSemantics(
      child: Container(
        width: MediaQuery.textScalerOf(context).scale(Spacing.xl),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: rankColor(theme.colorScheme, rank),
          borderRadius: BorderRadius.circular(Radii.xs),
        ),
        child: Text(
          '${rank ?? ''}',
          style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.surface),
        ),
      ),
    );
  }
}

/// One hue that fades as the rank drops, so it can't be mistaken for a status
/// colour, and dark enough for its number to be readable. "Other" is grey.
Color rankColor(ColorScheme scheme, int? rank) {
  if (rank == null) return scheme.outline;
  final isDark = scheme.brightness == Brightness.dark;
  final strongest = isDark ? scheme.primaryFixed : scheme.onPrimaryFixed;
  // As faint as the shades can go while staying above 4.5:1 on the surface.
  final faintest = Color.lerp(scheme.primary, scheme.surface, isDark ? 0.35 : 0.08)!;
  return Color.lerp(strongest, faintest, (rank - 1) / (maxRankedCategories - 1))!;
}
