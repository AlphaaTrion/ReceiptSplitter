import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Curated vibrant chart colors inspired by EvilCharts and Bklit UI.
class ChartPalette {
  static const List<Color> colors = [
    Color(0xFF10B981), // Emerald
    Color(0xFF06B6D4), // Cyan
    Color(0xFF8B5CF6), // Violet
    Color(0xFFF59E0B), // Amber
    Color(0xFFEC4899), // Rose
    Color(0xFF3B82F6), // Blue
    Color(0xFF14B8A6), // Teal
    Color(0xFFF97316), // Orange
    Color(0xFF6366F1), // Indigo
    Color(0xFF84CC16), // Lime
  ];

  static Color forIndex(int index) => colors[index % colors.length];
}

class ChartSegment {
  final String label;
  final double value;
  final Color color;

  const ChartSegment({
    required this.label,
    required this.value,
    required this.color,
  });
}

class TrendPoint {
  final String label;
  final double value;

  const TrendPoint({
    required this.label,
    required this.value,
  });
}

class BarEntry {
  final String label;
  final String? subtitle;
  final double value;
  final Color color;

  const BarEntry({
    required this.label,
    this.subtitle,
    required this.value,
    required this.color,
  });
}

class BalanceBarEntry {
  final String name;
  final double netBalance;

  const BalanceBarEntry({
    required this.name,
    required this.netBalance,
  });
}

/// Interactive animated Ring / Donut chart with glowing segments and replay,
/// inspired by Bklit UI & EvilCharts.
class AnimatedRingChart extends StatefulWidget {
  final List<ChartSegment> segments;
  final String currencySymbol;
  final String title;
  final String? subtitle;
  final double size;

  const AnimatedRingChart({
    super.key,
    required this.segments,
    required this.currencySymbol,
    required this.title,
    this.subtitle,
    this.size = 196,
  });

  @override
  State<AnimatedRingChart> createState() => _AnimatedRingChartState();
}

class _AnimatedRingChartState extends State<AnimatedRingChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _sweepAnimation;
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _sweepAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant AnimatedRingChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.segments.length != widget.segments.length) {
      _selectedIndex = null;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _replay() {
    setState(() => _selectedIndex = null);
    _controller.forward(from: 0);
  }

  void _handleTap(Offset localPosition, Size size, double total) {
    if (total <= 0 || widget.segments.isEmpty) return;
    final center = Offset(size.width / 2, size.height / 2);
    final dx = localPosition.dx - center.dx;
    final dy = localPosition.dy - center.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    final outerRadius = size.width / 2;
    final innerRadius = outerRadius - 34;

    if (dist < innerRadius * 0.7 || dist > outerRadius) {
      setState(() => _selectedIndex = null);
      return;
    }

    var angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;

    double current = 0;
    for (int i = 0; i < widget.segments.length; i++) {
      final sweep = (widget.segments[i].value / total) * 2 * math.pi;
      if (angle >= current && angle <= current + sweep) {
        setState(() {
          _selectedIndex = _selectedIndex == i ? null : i;
        });
        return;
      }
      current += sweep;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeSegments = widget.segments.where((s) => s.value > 0).toList();
    final total = activeSegments.fold<double>(0, (sum, s) => sum + s.value);
    if (total <= 0 || activeSegments.isEmpty) {
      return const SizedBox.shrink();
    }

    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = (_selectedIndex != null && _selectedIndex! < activeSegments.length)
        ? activeSegments[_selectedIndex!]
        : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: isDark ? cs.surfaceContainerHigh : cs.surface,
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withValues(alpha: isDark ? 0.08 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    if (widget.subtitle != null)
                      Text(
                        widget.subtitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.replay_rounded, size: 18),
                tooltip: 'Replay chart animation',
                visualDensity: VisualDensity.compact,
                onPressed: _replay,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: GestureDetector(
              onTapDown: (details) => _handleTap(
                details.localPosition,
                Size(widget.size, widget.size),
                total,
              ),
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _sweepAnimation,
                      builder: (context, _) {
                        return CustomPaint(
                          size: Size(widget.size, widget.size),
                          painter: _RingChartPainter(
                            segments: activeSegments,
                            total: total,
                            progress: _sweepAnimation.value,
                            selectedIndex: _selectedIndex,
                            trackColor: cs.surfaceContainerHighest.withValues(
                              alpha: isDark ? 0.5 : 0.8,
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(
                      width: widget.size * 0.58,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: Column(
                          key: ValueKey(selected?.label ?? 'total'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              selected?.label ?? 'Total',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: selected?.color ?? cs.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${widget.currencySymbol}${(selected?.value ?? total).toStringAsFixed(2)}',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (selected != null)
                              Text(
                                '${((selected.value / total) * 100).toStringAsFixed(1)}%',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: cs.onSurfaceVariant,
                                    ),
                              )
                            else
                              Text(
                                'Tap slice',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                                      fontSize: 10,
                                    ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(activeSegments.length, (i) {
              final seg = activeSegments[i];
              final pct = (seg.value / total) * 100;
              final isSelected = _selectedIndex == i;
              return GestureDetector(
                onTap: () => setState(() {
                  _selectedIndex = isSelected ? null : i;
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: isSelected
                        ? seg.color.withValues(alpha: isDark ? 0.28 : 0.16)
                        : cs.surfaceContainerHighest.withValues(alpha: isDark ? 0.45 : 0.55),
                    border: Border.all(
                      color: isSelected
                          ? seg.color.withValues(alpha: 0.85)
                          : Colors.transparent,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: seg.color,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: seg.color.withValues(alpha: 0.6),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${seg.label} ${pct.toStringAsFixed(0)}%',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _RingChartPainter extends CustomPainter {
  final List<ChartSegment> segments;
  final double total;
  final double progress;
  final int? selectedIndex;
  final Color trackColor;

  _RingChartPainter({
    required this.segments,
    required this.total,
    required this.progress,
    required this.selectedIndex,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 18.0;
    final baseRadius = (size.width / 2) - strokeWidth - 4;

    // Background track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, baseRadius, trackPaint);

    final gapAngle = segments.length > 1 ? 0.045 : 0.0;
    double startAngle = -math.pi / 2;

    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final fullSweep = (seg.value / total) * 2 * math.pi;
      final animatedSweep = math.max(0.0, (fullSweep - gapAngle) * progress);
      final isSelected = selectedIndex == i;
      final isDimmed = selectedIndex != null && !isSelected;

      final radius = isSelected ? baseRadius + 4.5 : baseRadius;
      final rect = Rect.fromCircle(center: center, radius: radius);

      if (animatedSweep > 0.005) {
        // Glow halo on active or all segments
        if (isSelected || !isDimmed) {
          final glowPaint = Paint()
            ..color = seg.color.withValues(alpha: isSelected ? 0.45 : 0.2)
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSelected ? strokeWidth + 6 : strokeWidth + 2
            ..strokeCap = StrokeCap.round
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, isSelected ? 8 : 4);
          canvas.drawArc(rect, startAngle + gapAngle / 2, animatedSweep, false, glowPaint);
        }

        final paint = Paint()
          ..color = isDimmed ? seg.color.withValues(alpha: 0.32) : seg.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? strokeWidth + 3 : strokeWidth
          ..strokeCap = StrokeCap.round;

        canvas.drawArc(rect, startAngle + gapAngle / 2, animatedSweep, false, paint);
      }

      startAngle += fullSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _RingChartPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.segments != segments;
  }
}

/// Interactive animated Gradient Area / Line chart with drag-to-scrub tooltip,
/// inspired by EvilCharts & Bklit UI.
class AnimatedAreaTrendChart extends StatefulWidget {
  final List<TrendPoint> points;
  final String currencySymbol;
  final String title;
  final String? subtitle;
  final Color? accentColor;
  final double height;

  const AnimatedAreaTrendChart({
    super.key,
    required this.points,
    required this.currencySymbol,
    required this.title,
    this.subtitle,
    this.accentColor,
    this.height = 170,
  });

  @override
  State<AnimatedAreaTrendChart> createState() => _AnimatedAreaTrendChartState();
}

class _AnimatedAreaTrendChartState extends State<AnimatedAreaTrendChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _revealAnimation;
  int? _activeIndex;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _revealAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant AnimatedAreaTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points.length != widget.points.length) {
      _activeIndex = null;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _replay() {
    setState(() => _activeIndex = null);
    _controller.forward(from: 0);
  }

  void _updateScrub(double localX, double width) {
    if (widget.points.length < 2) return;
    const padLeft = 10.0;
    const padRight = 10.0;
    final usableWidth = math.max(1.0, width - padLeft - padRight);
    final fraction = ((localX - padLeft) / usableWidth).clamp(0.0, 1.0);
    final idx = (fraction * (widget.points.length - 1)).round();
    if (_activeIndex != idx) {
      setState(() => _activeIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.length < 2) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.accentColor ?? const Color(0xFF10B981);
    final activePoint = _activeIndex != null && _activeIndex! < widget.points.length
        ? widget.points[_activeIndex!]
        : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: isDark ? cs.surfaceContainerHigh : cs.surface,
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.08 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    if (activePoint != null)
                      Text(
                        '${activePoint.label}  •  ${widget.currencySymbol}${activePoint.value.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w700,
                            ),
                      )
                    else if (widget.subtitle != null)
                      Text(
                        widget.subtitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.replay_rounded, size: 18),
                tooltip: 'Replay chart animation',
                visualDensity: VisualDensity.compact,
                onPressed: _replay,
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return GestureDetector(
                onTapDown: (d) => _updateScrub(d.localPosition.dx, width),
                onHorizontalDragStart: (d) => _updateScrub(d.localPosition.dx, width),
                onHorizontalDragUpdate: (d) => _updateScrub(d.localPosition.dx, width),
                onHorizontalDragEnd: (_) => setState(() => _activeIndex = null),
                child: SizedBox(
                  height: widget.height,
                  width: width,
                  child: AnimatedBuilder(
                    animation: _revealAnimation,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _AreaTrendPainter(
                          points: widget.points,
                          progress: _revealAnimation.value,
                          accentColor: accent,
                          gridColor: cs.outlineVariant.withValues(alpha: isDark ? 0.3 : 0.45),
                          labelColor: cs.onSurfaceVariant,
                          activeIndex: _activeIndex,
                          currencySymbol: widget.currencySymbol,
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.points.first.label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
              ),
              Text(
                'Drag to inspect',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant.withValues(alpha: 0.65),
                      fontSize: 10,
                    ),
              ),
              Text(
                widget.points.last.label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AreaTrendPainter extends CustomPainter {
  final List<TrendPoint> points;
  final double progress;
  final Color accentColor;
  final Color gridColor;
  final Color labelColor;
  final int? activeIndex;
  final String currencySymbol;

  _AreaTrendPainter({
    required this.points,
    required this.progress,
    required this.accentColor,
    required this.gridColor,
    required this.labelColor,
    required this.activeIndex,
    required this.currencySymbol,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    const padLeft = 10.0;
    const padRight = 10.0;
    const padTop = 14.0;
    const padBottom = 10.0;

    final chartW = size.width - padLeft - padRight;
    final chartH = size.height - padTop - padBottom;

    final maxVal = points.map((p) => p.value).reduce(math.max);
    final safeMax = maxVal <= 0 ? 1.0 : maxVal * 1.15;

    // Dashed horizontal grid lines (EvilCharts style)
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (int row = 0; row <= 3; row++) {
      final y = padTop + (chartH * row / 3);
      double x = padLeft;
      while (x < size.width - padRight) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 4, size.width - padRight), y),
          gridPaint,
        );
        x += 9;
      }
    }

    // Compute screen coordinates
    final coords = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = padLeft + (chartW * i / (points.length - 1));
      final normY = (points[i].value / safeMax).clamp(0.0, 1.0);
      final y = padTop + chartH * (1 - normY);
      coords.add(Offset(x, y));
    }

    // Smooth cubic bezier path
    final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (int i = 0; i < coords.length - 1; i++) {
      final p0 = coords[i];
      final p1 = coords[i + 1];
      final cpX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(cpX, p0.dy, cpX, p1.dy, p1.dx, p1.dy);
    }

    final areaPath = Path.from(linePath)
      ..lineTo(coords.last.dx, padTop + chartH)
      ..lineTo(coords.first.dx, padTop + chartH)
      ..close();

    // Clip to animated reveal width
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));

    // Gradient fill
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.34),
          accentColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, padTop, size.width, chartH));
    canvas.drawPath(areaPath, fillPaint);

    // Glow behind stroke
    final glowPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawPath(linePath, glowPaint);

    // Crisp main line
    final strokePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    // Subtle dots on points when sparse
    if (coords.length <= 12) {
      final dotPaint = Paint()..color = accentColor;
      for (int i = 0; i < coords.length; i++) {
        if (i == activeIndex) continue;
        canvas.drawCircle(coords[i], 3.0, dotPaint);
      }
    }

    canvas.restore();

    // Active scrub indicator
    if (activeIndex != null && activeIndex! < coords.length && progress > 0.85) {
      final pt = coords[activeIndex!];
      final guidePaint = Paint()
        ..color = accentColor.withValues(alpha: 0.55)
        ..strokeWidth = 1.2;
      double y = padTop;
      while (y < padTop + chartH) {
        canvas.drawLine(
          Offset(pt.dx, y),
          Offset(pt.dx, math.min(y + 4, padTop + chartH)),
          guidePaint,
        );
        y += 8;
      }

      // Outer glow ring
      canvas.drawCircle(
        pt,
        10,
        Paint()..color = accentColor.withValues(alpha: 0.24),
      );
      canvas.drawCircle(pt, 5.5, Paint()..color = Colors.white);
      canvas.drawCircle(pt, 3.8, Paint()..color = accentColor);
    }
  }

  @override
  bool shouldRepaint(covariant _AreaTrendPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeIndex != activeIndex ||
        oldDelegate.points != points;
  }
}

/// Animated Glowing Bar indicator (replaces plain LinearProgressIndicator)
/// inspired by EvilCharts Glowing Bar.
class AnimatedGlowBar extends StatelessWidget {
  final double fraction;
  final Color color;
  final double height;

  const AnimatedGlowBar({
    super.key,
    required this.fraction,
    required this.color,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clamped = fraction.clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          height: height,
          width: constraints.maxWidth,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height),
            color: cs.surfaceContainerHighest.withValues(alpha: isDark ? 0.5 : 0.75),
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: clamped),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, val, _) {
              final barW = constraints.maxWidth * val;
              return Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: barW,
                  height: height,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(height),
                    gradient: LinearGradient(
                      colors: [
                        color.withValues(alpha: 0.75),
                        color,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: isDark ? 0.45 : 0.28),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Diverging zero-centered Balance Bar Chart for Group Splits,
/// showing who is owed (green right) vs who owes (coral/red left).
class AnimatedBalanceDivergingChart extends StatelessWidget {
  final List<BalanceBarEntry> entries;
  final String currencySymbol;

  const AnimatedBalanceDivergingChart({
    super.key,
    required this.entries,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();

    final maxAbs = entries
        .map((e) => e.netBalance.abs())
        .fold<double>(0.0, math.max);
    if (maxAbs < 0.01) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const posColor = Color(0xFF10B981);
    const negColor = Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: isDark ? cs.surfaceContainerHigh : cs.surface,
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Balance Overview',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Row(
                children: [
                  _legendDot(context, negColor, 'Owes'),
                  const SizedBox(width: 10),
                  _legendDot(context, posColor, 'Owed'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...entries.map((entry) {
            final ratio = (entry.netBalance.abs() / maxAbs).clamp(0.0, 1.0);
            final isPositive = entry.netBalance > 0.005;
            final isNegative = entry.netBalance < -0.005;
            final barColor = isPositive
                ? posColor
                : isNegative
                    ? negColor
                    : cs.outline;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 68,
                    child: Text(
                      entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final halfW = constraints.maxWidth / 2;
                        return TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: ratio),
                          duration: const Duration(milliseconds: 650),
                          curve: Curves.easeOutCubic,
                          builder: (context, animVal, _) {
                            final barW = math.max(
                              isPositive || isNegative ? 6.0 : 0.0,
                              halfW * animVal,
                            );
                            return SizedBox(
                              height: 16,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Track
                                  Container(
                                    height: 8,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(4),
                                      color: cs.surfaceContainerHighest.withValues(
                                        alpha: isDark ? 0.45 : 0.7,
                                      ),
                                    ),
                                  ),
                                  // Center zero line
                                  Container(
                                    width: 1.5,
                                    height: 16,
                                    color: cs.outline.withValues(alpha: 0.6),
                                  ),
                                  // Diverging bar
                                  if (isPositive)
                                    Positioned(
                                      left: halfW,
                                      child: Container(
                                        width: barW,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          borderRadius: const BorderRadius.horizontal(
                                            right: Radius.circular(5),
                                          ),
                                          gradient: LinearGradient(
                                            colors: [
                                              posColor.withValues(alpha: 0.7),
                                              posColor,
                                            ],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: posColor.withValues(alpha: 0.35),
                                              blurRadius: 6,
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  else if (isNegative)
                                    Positioned(
                                      right: halfW,
                                      child: Container(
                                        width: barW,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          borderRadius: const BorderRadius.horizontal(
                                            left: Radius.circular(5),
                                          ),
                                          gradient: LinearGradient(
                                            colors: [
                                              negColor,
                                              negColor.withValues(alpha: 0.7),
                                            ],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: negColor.withValues(alpha: 0.35),
                                              blurRadius: 6,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 68,
                    child: Text(
                      '${isPositive ? '+' : ''}$currencySymbol${entry.netBalance.toStringAsFixed(2)}',
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: barColor,
                          ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _legendDot(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
