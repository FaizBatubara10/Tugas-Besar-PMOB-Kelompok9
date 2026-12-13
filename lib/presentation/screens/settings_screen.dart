import 'package:unand_space/services/app_session.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/config/routing/app_routes.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/core/utils/image_source.dart';
import 'package:unand_space/core/utils/validators.dart';
import 'package:unand_space/presentation/viewmodels/profile_view_model.dart';
import 'package:unand_space/presentation/viewmodels/theme_view_model.dart';
import 'package:unand_space/presentation/widgets/settings_widgets.dart';
import 'package:unand_space/notification_service.dart';

import 'account_settings_screen.dart';
import 'hidden_content_screen.dart';

/// Hub Pengaturan: Pengaturan akun, konten yang disembunyikan, dan Keluar.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu masuk lagi untuk memakai UnandSpace.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: context.adaptiveError),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final navigator = Navigator.of(context);
    await NotificationService.unregisterInstallationIdWithBackend();
    // Buang token dan semua data akun ini (profil, notifikasi, cache utas)
    // supaya akun berikutnya tidak memakai data akun sebelumnya.
    AppSession.signOut();
    // Hapus seluruh riwayat navigasi supaya tombol back tidak bisa kembali.
    navigator.pushNamedAndRemoveUntil<void>(AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<ProfileViewModel>().profile;
    final themeVM = context.watch<ThemeViewModel>();

    return Scaffold(
      appBar: const SettingsAppBar(title: 'Pengaturan'),
      body: SafeArea(
        top: false,
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _AccountHeader(
                fullName: account.fullName,
                username: account.username,
                email: Validators.normalizeEmail(UserProfile.current.email),
                avatarAsset: account.avatarAsset,
              ),
              const SizedBox(height: 16),
              SettingsGroup(
                children: [
                  SettingsTile(
                    icon: Icons.manage_accounts_outlined,
                    title: 'Pengaturan akun',
                    subtitle: 'Edit profil dan ubah kata sandi',
                    onTap: () => _open(context, const AccountSettingsScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.visibility_off_outlined,
                    title: 'Utas & komentar disembunyikan',
                    subtitle: 'Tampilkan kembali konten yang kamu sembunyikan',
                    onTap: () => _open(context, const HiddenContentScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ─── Toggle Dark / Light Mode ──────────────────────────
              SettingsGroup(
                children: [
                  _ThemeToggleTile(
                    isDark: themeVM.isDark,
                    onToggle: () => themeVM.toggleTheme(),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              SettingsGroup(
                children: [
                  SettingsTile(
                    icon: Icons.logout,
                    title: 'Keluar',
                    destructive: true,
                    onTap: () => _confirmLogout(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Toggle tile Dark/Light ─────────────────────────────────────────────────

class _ThemeToggleTile extends StatelessWidget {
  const _ThemeToggleTile({required this.isDark, required this.onToggle});

  final bool isDark;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onToggle,
      leading: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) =>
            RotationTransition(turns: animation, child: child),
        child: Icon(
          isDark ? Icons.dark_mode : Icons.light_mode,
          key: ValueKey(isDark),
          size: 20,
          color: context.adaptivePrimary,
        ),
      ),
      title: Text(
        'Mode Tampilan',
        style: TextStyle(
          color: context.adaptiveTextPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        isDark ? 'Mode gelap aktif' : 'Mode terang aktif',
        style: TextStyle(color: context.adaptiveTextSecondary, fontSize: 12),
      ),
      trailing: Switch(
        value: isDark,
        onChanged: (_) => onToggle(),
        activeThumbColor: context.adaptivePrimary,
      ),
    );
  }
}

// ─── Account Header ─────────────────────────────────────────────────────────

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({
    required this.fullName,
    required this.username,
    this.email = '',
    this.avatarAsset,
  });

  final String fullName;
  final String username;
  final String email;
  final String? avatarAsset;

  @override
  Widget build(BuildContext context) {
    final avatarProvider = imageProviderFor(avatarAsset);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        border: Border.all(color: context.adaptiveBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: context.adaptivePrimary.withValues(alpha: 0.12),
            backgroundImage: avatarProvider,
            child: avatarProvider != null
                ? null
                : Text(
                    UserProfile.initialsOf(fullName),
                    style: TextStyle(
                      color: context.adaptivePrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.adaptiveTextPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (username.isNotEmpty)
                  Text(
                    '@$username',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.adaptiveTextSecondary,
                      fontSize: 12,
                    ),
                  ),
                if (email.isNotEmpty)
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.adaptivePrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
