import 'package:flutter/material.dart';

import '../../../core/constants/status.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/status_badge.dart';
import '../domain/tables_repository.dart';

class TableCard extends StatelessWidget {
  const TableCard({super.key, required this.table, required this.onTap});

  final RestaurantTable table;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final occupied = table.status == 'OCCUPIED';
    final dirty = table.status == 'NEEDS_CLEANING';
    const secondary = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.ink600);

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Meja ${table.number}, ${statusLabel(table.status)}, kapasitas ${table.capacity}',
      child: Container(
        decoration: BoxDecoration(
          color: occupied ? AppColors.amber100 : (dirty ? AppColors.ink100 : Colors.white),
          borderRadius: BorderRadius.circular(20),
          boxShadow: dirty ? null : cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Text(table.number, style: displayStyle(26))),
                      const Icon(Icons.people_outline, size: 14, color: AppColors.ink600),
                      const SizedBox(width: 4),
                      Text(occupied && table.guests != null ? '${table.guests}/${table.capacity}' : '${table.capacity}',
                          style: secondary),
                    ],
                  ),
                  const SizedBox(height: 10),
                  StatusBadge.code(table.status),
                  const Spacer(),
                  if (occupied)
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 13, color: StatusTone.warning.foreground),
                        const SizedBox(width: 4),
                        Text(minutesAgo(table.openedAt),
                            style: secondary.copyWith(fontWeight: FontWeight.w600, color: StatusTone.warning.foreground)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(rp(table.runningTotal),
                              textAlign: TextAlign.right,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
