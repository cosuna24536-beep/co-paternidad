import '../utils/money.dart';
import 'package:flutter/material.dart';
import '../models/expense_stats.dart';
import '../theme/app_theme.dart';
import 'segmented_tabs.dart';

/// Barras agrupadas (tu aporte vs el otro padre/madre) con rangos 7D/1M/3M/1A.
/// Plano, sin gradientes.
class ExpenseChart extends StatefulWidget {
  final List<dynamic> expenses;
  final String? myUserId;
  final DateTime? now;

  const ExpenseChart({
    super.key,
    required this.expenses,
    required this.myUserId,
    this.now,
  });

  @override
  State<ExpenseChart> createState() => _ExpenseChartState();
}

class _ExpenseChartState extends State<ExpenseChart> {
  ExpenseRange _range = ExpenseRange.m3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mineColor = theme.colorScheme.primary;
    final otherColor = isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight;
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    final buckets = expenseSeries(
      expenses: widget.expenses,
      myUserId: widget.myUserId,
      range: _range,
      now: widget.now ?? DateTime.now(),
    );
    var peak = 0.0;
    for (final b in buckets) {
      if (b.mine > peak) peak = b.mine;
      if (b.other > peak) peak = b.other;
    }
    final total = buckets.fold<double>(0, (s, b) => s + b.total);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Gastos por padre',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
                ),
              ),
            ),
            Text(
              fmtMoney(total, 0),
              style: AppTypography.mono(
                fontSize: AppTypography.label14,
                fontWeight: FontWeight.w700,
                color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
              ),
            ),
          ],
        ),
        AppSpacing.v8,
        AppSegmentedTabs<ExpenseRange>(
          values: ExpenseRange.values,
          value: _range,
          labelOf: expenseRangeLabel,
          onChanged: (r) => setState(() => _range = r),
        ),
        AppSpacing.v12,
        SizedBox(
          height: 120,
          child: total <= 0
              ? Center(
                  child: Text(
                    'Sin gastos en este periodo',
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      color: muted,
                    ),
                  ),
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final b in buckets)
                      Expanded(
                        child: _Bars(
                          bucket: b,
                          peak: peak,
                          mineColor: mineColor,
                          otherColor: otherColor,
                          muted: muted,
                        ),
                      ),
                  ],
                ),
        ),
        AppSpacing.v8,
        Row(
          children: [
            _Dot(color: mineColor, label: 'Tú', muted: muted),
            AppSpacing.h16,
            _Dot(color: otherColor, label: 'Otro padre/madre', muted: muted),
          ],
        ),
      ],
    );
  }
}

class _Bars extends StatelessWidget {
  final ExpenseBucket bucket;
  final double peak;
  final Color mineColor;
  final Color otherColor;
  final Color muted;
  const _Bars({
    required this.bucket,
    required this.peak,
    required this.mineColor,
    required this.otherColor,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    const maxH = 92.0;
    double h(double v) => peak <= 0 || v <= 0 ? 0 : (v / peak * maxH).clamp(3, maxH);
    return Semantics(
      label:
          '${bucket.label}: tú ${fmtMoney(bucket.mine, 0)}, otro ${fmtMoney(bucket.other, 0)}',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                width: 8,
                height: h(bucket.mine),
                decoration: BoxDecoration(
                  color: mineColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ),
              const SizedBox(width: 2),
              Container(
                width: 8,
                height: h(bucket.other),
                decoration: BoxDecoration(
                  color: otherColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ),
            ],
          ),
          AppSpacing.v4,
          Text(
            bucket.label,
            maxLines: 1,
            style: AppTypography.sans(fontSize: AppTypography.caption12, color: muted),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final String label;
  final Color muted;
  const _Dot({required this.color, required this.label, required this.muted});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        AppSpacing.h4,
        Text(
          label,
          style: AppTypography.sans(fontSize: AppTypography.caption12, color: muted),
        ),
      ],
    );
  }
}
