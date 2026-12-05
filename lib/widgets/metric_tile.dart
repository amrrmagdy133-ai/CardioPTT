import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class MetricTile extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final Color accentColor;
  final IconData icon;
  final String? subtitle;
  final bool isHero;

  const MetricTile({
    super.key,
    required this.title,
    required this.value,
    required this.unit,
    required this.accentColor,
    required this.icon,
    this.subtitle,
    this.isHero = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isHero ? 16 : 14),
      decoration: BoxDecoration(
        color: CardioColors.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isHero ? accentColor.withOpacity(0.45) : CardioColors.border,
          width: isHero ? 1.3 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CardioColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    style: CardioTheme.tabularNumber(
                      fontSize: isHero ? 40 : 32,
                      color: accentColor,
                    ),
                  ),
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(
                  unit,
                  style: const TextStyle(
                    color: CardioColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: CardioColors.muted, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}
