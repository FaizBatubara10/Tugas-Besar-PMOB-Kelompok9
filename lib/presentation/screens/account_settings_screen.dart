import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/models/account_profile.dart';
import 'package:unand_space/presentation/viewmodels/profile_view_model.dart';
import 'package:unand_space/presentation/widgets/settings_widgets.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';

/// Pengaturan akun: Edit Profil dan Ubah Kata Sandi.
class AccountSettingsScreen extends StatelessWidget {
  const AccountSettingsScreen({super.key});

  Future<void> _openEditProfile(BuildContext context) async {
    final vm = context.read<ProfileViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final updated = await Navigator.push<AccountProfile>(
      context,
      MaterialPageRoute<AccountProfile>(
        builder: (_) => EditProfileScreen(initial: vm.profile),
      ),
    );
    if (updated == null) return;
    vm.saveProfile(updated);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Profil berhasil diperbarui.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _openChangePassword(BuildContext context) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const ChangePasswordScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SettingsAppBar(title: 'Pengaturan Akun'),
      body: SafeArea(
        top: false,
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              SettingsGroup(
                children: [
                  SettingsTile(
                    icon: Icons.edit_outlined,
                    title: 'Edit Profil',
                    subtitle: 'Ubah nama, username, bio, dan tautan',
                    onTap: () => _openEditProfile(context),
                  ),
                  SettingsTile(
                    icon: Icons.lock_outline,
                    title: 'Ubah Kata Sandi',
                    subtitle: 'Perbarui kata sandi akunmu',
                    onTap: () => _openChangePassword(context),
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