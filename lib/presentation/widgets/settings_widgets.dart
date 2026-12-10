import 'package:flutter/material.dart';

import 'package:unand_space/core/theme/app_theme.dart';

/// Warna lokal halaman Pengaturan (sama dengan yang dipakai profile_screen).
abstract final class SettingsColors {
  static const green = Color(0xFF007A33);
  static const text = Color(0xFF0B1C30);
  static const muted = Color(0xFF3F4A3E);
  static const divider = Color(0xFFE5EEFF);
  static const danger = Color(0xFFBA1A1A);
}

/// AppBar seragam untuk seluruh layar Pengaturan.
class SettingsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SettingsAppBar({super.key, required this.title});

  final String title;

  @override
  Size get preferredSize => const Size.fromHeight(57);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 56,
      leadingWidth: 44,
      leading: IconButton(
        tooltip: 'Kembali',
        onPressed: () => Navigator.maybePop(context),
        icon: const Icon(Icons.arrow_back, size: 22),
      ),
      title: Text(title),
      titleSpacing: 0,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: context.adaptiveBorder),
      ),
    );
  }
}

/// Kartu berbingkai yang membungkus beberapa [SettingsTile].
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        border: Border.all(color: context.adaptiveBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              Divider(height: 1, color: context.adaptiveBorder),
          ],
        ],
      ),
    );
  }
}

/// Satu baris menu. [destructive] dipakai untuk aksi berbahaya (Keluar).
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final accent = destructive ? context.adaptiveError : context.adaptivePrimary;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, size: 20, color: accent),
      title: Text(
        title,
        style: TextStyle(
          color: destructive ? context.adaptiveError : context.adaptiveTextPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: TextStyle(color: context.adaptiveTextSecondary, fontSize: 12),
            ),
      trailing: destructive
          ? null
          : Icon(
              Icons.chevron_right,
              size: 20,
              color: context.adaptiveTextSecondary,
            ),
    );
  }
}