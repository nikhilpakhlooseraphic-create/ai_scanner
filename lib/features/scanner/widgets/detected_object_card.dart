import 'package:flutter/material.dart';

import '../models/scan_result.dart';
import 'category_style.dart';

/// One detected object: category icon, name, confidence and a short fact.
class DetectedObjectCard extends StatelessWidget {
  const DetectedObjectCard({
    super.key,
    required this.object,
    this.isTopMatch = false,
  });

  final DetectedObject object;

  /// Highlights the most prominent object with a badge and accent border.
  final bool isTopMatch;

  /// Green / amber / red so users read confidence at a glance.
  static Color confidenceColor(double value) {
    if (value >= 0.8) return const Color(0xFF2E7D32);
    if (value >= 0.5) return const Color(0xFFF9A825);
    return const Color(0xFFC62828);
  }

  static String confidenceLabel(double value) {
    if (value >= 0.8) return 'High';
    if (value >= 0.5) return 'Medium';
    return 'Low';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = CategoryStyle.of(object.category);
    final confidence = object.confidence.clamp(0.0, 1.0);
    final barColor = confidenceColor(confidence);

    return Card(
      shape: isTopMatch
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: scheme.primary, width: 1.5),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: style.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(style.icon, color: style.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        object.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        style.label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: style.color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isTopMatch)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Best match',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            if (object.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                object.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: confidence,
                      minHeight: 6,
                      color: barColor,
                      backgroundColor: barColor.withValues(alpha: 0.15),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${confidenceLabel(confidence)} · '
                  '${(confidence * 100).round()}%',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: barColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
