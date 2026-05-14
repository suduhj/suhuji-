import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 自定义底部导航栏（仙途、功法、修为、仙府）
class BottomTabBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const BottomTabBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _tabs = [
    ('仙途', Icons.maps_home_work_outlined, Icons.maps_home_work),
    ('功法', Icons.auto_stories_outlined, Icons.auto_stories),
    ('修为', Icons.bolt_outlined, Icons.bolt),
    ('仙府', Icons.account_balance_outlined, Icons.account_balance),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : const Color(0xFFF8FAFC),
        border: Border(
          top: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(_tabs.length, (i) {
            final (label, iconOutlined, iconFilled) = _tabs[i];
            final selected = i == currentIndex;
            final color = selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.45);
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onTap(i);
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(selected ? iconFilled : iconOutlined, size: 24, color: color),
                    const SizedBox(height: 2),
                    Text(label,
                        style: TextStyle(fontSize: 11, color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.normal)),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
