import 'package:flutter/material.dart';

import 'package:unand_space/core/theme/app_theme.dart';

/// Shared bottom navigation; the create action can be hidden on selected screens.
class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final int unreadCount;
  final bool showCreateButton;
  final Color? selectedColor;
  final Color? backgroundColor;
  final ValueChanged<int>
  onTap; // 0 Beranda, 1 Komunitas, 2 Notifikasi, 3 Profil
  final VoidCallback onCreate;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onCreate,
    this.unreadCount = 0,
    this.showCreateButton = true,
    this.selectedColor,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveSelectedColor = selectedColor ?? context.adaptivePrimary;
    final effectiveBgColor = backgroundColor ?? context.adaptiveSurface;

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.adaptiveBorder)),
      ),
      child: SafeArea(
        top: false,
        child: ColoredBox(
          color: effectiveBgColor,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _item(context, 0, Icons.home_outlined, Icons.home, 'Beranda', effectiveSelectedColor),
                _item(context, 1, Icons.forum_outlined, Icons.forum, 'Komunitas', effectiveSelectedColor),
                if (showCreateButton)
                  Expanded(
                    child: Center(
                      child: Transform.translate(
                        offset: const Offset(0, -10),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: context.isDarkMode
                                  ? const [
                                      AppColors.darkPrimary,
                                      Color(0xFF5CC48B),
                                    ]
                                  : const [
                                      AppColors.primary,
                                      AppColors.accent,
                                    ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: context.adaptivePrimary.withValues(
                                  alpha: context.isDarkMode ? 0.18 : 0.35,
                                ),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: onCreate,
                              child: Tooltip(
                                message: 'Buat Utas',
                                child: SizedBox(
                                  width: 52,
                                  height: 52,
                                  child: Icon(
                                    Icons.add,
                                    color: context.adaptiveOnPrimary,
                                    size: 30,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                _item(
                  context,
                  2,
                  Icons.notifications_outlined,
                  Icons.notifications,
                  'Notifikasi',
                  effectiveSelectedColor,
                  badge: unreadCount,
                ),
                _item(context, 3, Icons.person_outline, Icons.person, 'Profil', effectiveSelectedColor),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    int index,
    IconData icon,
    IconData activeIcon,
    String label,
    Color accentColor, {
    int badge = 0,
  }) {
    final selected = currentIndex == index;
    final color = selected ? accentColor : context.adaptiveTextSecondary;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
              decoration: BoxDecoration(
                color: selected
                    ? accentColor.withValues(alpha: 0.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Badge(
                isLabelVisible: badge > 0,
                label: Text('$badge'),
                child: Icon(selected ? activeIcon : icon, color: color),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: AppTypography.caption,
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
