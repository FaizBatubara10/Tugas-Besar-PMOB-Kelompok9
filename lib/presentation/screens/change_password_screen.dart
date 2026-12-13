import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/presentation/viewmodels/change_password_view_model.dart';
import 'package:unand_space/presentation/widgets/settings_widgets.dart';

/// Layar ubah kata sandi (validasi lokal, belum terhubung backend).
class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ChangePasswordViewModel>(
      create: (_) => ChangePasswordViewModel(),
      child: const _ChangePasswordView(),
    );
  }
}

class _ChangePasswordView extends StatefulWidget {
  const _ChangePasswordView();

  @override
  State<_ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<_ChangePasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _oldController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _oldController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final vm = context.read<ChangePasswordViewModel>();
    try {
      await vm.save(
        oldPassword: _oldController.text,
        newPassword: _newController.text,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kata sandi berhasil diperbarui.'),
        duration: Duration(seconds: 2),
      ),
    );
    Navigator.pop(context);
  }

  OutlineInputBorder _border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  InputDecoration _decoration({
    required String label,
    required bool obscured,
    required VoidCallback onToggle,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: const Icon(Icons.lock_outline, size: 20),
      suffixIcon: IconButton(
        tooltip: obscured ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
        onPressed: onToggle,
        icon: Icon(
          obscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 20,
        ),
      ),
      border: _border(context.adaptiveBorder),
      enabledBorder: _border(context.adaptiveBorder),
      focusedBorder: _border(context.adaptivePrimary, 1.6),
      errorBorder: _border(context.adaptiveError),
      focusedErrorBorder: _border(context.adaptiveError, 1.6),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChangePasswordViewModel>();

    return Scaffold(
      appBar: const SettingsAppBar(title: 'Ubah Kata Sandi'),
      body: SafeArea(
        top: false,
        child: ResponsiveCenter(
          child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                children: [
                  TextFormField(
                    controller: _oldController,
                    obscureText: vm.obscureOld,
                    textInputAction: TextInputAction.next,
                    decoration: _decoration(
                      label: 'Kata sandi lama',
                      obscured: vm.obscureOld,
                      onToggle: vm.toggleOld,
                    ),
                    validator: vm.validateOld,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _newController,
                    obscureText: vm.obscureNew,
                    textInputAction: TextInputAction.next,
                    decoration: _decoration(
                      label: 'Kata sandi baru',
                      obscured: vm.obscureNew,
                      onToggle: vm.toggleNew,
                    ),
                    validator: (value) =>
                        vm.validateNew(value, _oldController.text),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirmController,
                    obscureText: vm.obscureConfirm,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: _decoration(
                      label: 'Konfirmasi kata sandi baru',
                      obscured: vm.obscureConfirm,
                      onToggle: vm.toggleConfirm,
                    ),
                    validator: (value) =>
                        vm.validateConfirm(value, _newController.text),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Gunakan minimal 8 karakter dengan kombinasi huruf dan angka.',
              style: TextStyle(color: context.adaptiveTextSecondary, fontSize: 12),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: vm.isSaving ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: context.adaptivePrimary,
                foregroundColor: context.adaptiveOnPrimary,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: vm.isSaving
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.adaptiveOnPrimary,
                      ),
                    )
                  : const Text('Simpan Kata Sandi'),
            ),
          ],
        ),
        ),
      ),
    );
  }
}