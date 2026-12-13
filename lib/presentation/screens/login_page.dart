import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/config/routing/app_routes.dart';
import 'package:unand_space/services/api_service.dart';
import 'package:unand_space/services/token_store.dart';
import 'package:unand_space/presentation/viewmodels/notification_view_model.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/validators.dart';
import 'package:unand_space/core/utils/deep_link_handler.dart';
import 'package:unand_space/notification_service.dart';

class UnandspaceCampusAuthentication extends StatefulWidget {
  const UnandspaceCampusAuthentication({super.key});

  @override
  State<UnandspaceCampusAuthentication> createState() =>
      _UnandspaceCampusAuthenticationState();
}

class _UnandspaceCampusAuthenticationState
    extends State<UnandspaceCampusAuthentication> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _remember = true;
  bool _loading = false;

  InputDecoration _decoration(
    BuildContext context,
    IconData icon, {
    Widget? suffix,
  }) => InputDecoration(
    filled: true,
    fillColor: context.isDarkMode
        ? AppColors.darkSurfaceVariant
        : const Color(0xFFF2F4F6),
    prefixIcon: Icon(icon, size: 20),
    suffixIcon: suffix,
    contentPadding: const EdgeInsets.symmetric(vertical: 15),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );

  /// Login ke backend (POST /auth/login). Token disimpan di ApiService
  /// supaya semua request berikutnya membawa header Authorization.
  Future<void> _login() async {
    if (_loading) return;
    // Email dinormalkan (trim + huruf kecil) sama seperti di backend.
    final email = Validators.normalizeEmail(_email.text);
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      _showError('Email dan password wajib diisi.');
      return;
    }
    // Backend juga menerima username / nama depan email tanpa "@".
    // Jika memakai "@", formatnya harus email kampus yang valid.
    if (email.contains('@')) {
      final emailError = Validators.email(email);
      if (emailError != null) {
        _showError(emailError);
        return;
      }
    }
    debugPrint('Login: panjang sandi=${password.length}');
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.post(
        '/auth/login',
        body: {'email': email, 'password': password},
      );
      final data = Map<String, dynamic>.from(res as Map);
      final token = data['token'].toString();
      ApiService.instance.setToken(token);
      // "Ingat saya": simpan token supaya tidak perlu login ulang.
      if (_remember) {
        await TokenStore.save(token);
      } else {
        await TokenStore.clear();
      }
      await NotificationService.registerInstallationIdWithBackend();
      UserProfile.current = UserProfile.fromApi(
        Map<String, dynamic>.from(data['user'] as Map),
      );
      if (!mounted) return;
      // Muat notifikasi milik user yang baru login.
      try {
        context.read<NotificationViewModel>().refresh();
      } catch (_) {}
      Navigator.of(context)
          .pushNamedAndRemoveUntil<void>(AppRoutes.home, (_) => false);
      DeepLinkHandler.openPending();
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme
        .apply(fontFamily: GoogleFonts.plusJakartaSans().fontFamily);
    final green = context.adaptivePrimary;
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              right: -100,
              top: -96,
              child: Container(
                width: 288,
                height: 288,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? const Color(0x1A4CAF50)
                      : const Color(0x33ADEDD3),
                ),
              ),
            ),
            Positioned(
              left: -80,
              bottom: -60,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? const Color(0x1A66BB6A)
                      : const Color(0x3F85F8C4),
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const SizedBox(height: 40),
                      ClipOval(
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 96,
                          height: 96,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Selamat Datang di\nUnandSpace',
                        textAlign: TextAlign.center,
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Masuk dengan akun email kampus Unand',
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: 24),
                      Card(
                        elevation: isDark ? 4 : 1,
                        color: context.adaptiveSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Email Kampus', style: text.labelMedium),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                autocorrect: false,
                                enableSuggestions: false,
                                textCapitalization: TextCapitalization.none,
                                autofillHints: const [AutofillHints.email],
                                decoration: _decoration(
                                  context,
                                  Icons.mail_outline,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Kata Sandi', style: text.labelMedium),
                                  Text(
                                    'Lupa kata sandi?',
                                    style: text.labelSmall?.copyWith(
                                      color: green,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _password,
                                obscureText: _obscure,
                                // Tanpa koreksi otomatis supaya keyboard tidak
                                // mengubah/menambah karakter saat sandi ditampilkan.
                                autocorrect: false,
                                enableSuggestions: false,
                                textCapitalization: TextCapitalization.none,
                                keyboardType: TextInputType.visiblePassword,
                                decoration: _decoration(
                                  context,
                                  Icons.lock_outline,
                                  suffix: IconButton(
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                    ),
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Checkbox(
                                    value: _remember,
                                    activeColor: green,
                                    onChanged: (v) =>
                                        setState(() => _remember = v ?? false),
                                  ),
                                  Text('Ingat saya', style: text.bodySmall),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: green,
                                    foregroundColor: context.adaptiveOnPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: _loading ? null : _login,
                                  label: Text(
                                    _loading ? 'Memproses...' : 'Masuk',
                                  ),
                                  icon: const Icon(
                                    Icons.arrow_forward,
                                    size: 18,
                                  ),
                                  iconAlignment: IconAlignment.end,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Center(
                                child: Text.rich(
                                  TextSpan(
                                    text: 'Belum punya akun? ',
                                    style: text.bodySmall,
                                    children: [
                                      TextSpan(
                                        text: 'Daftar',
                                        style: TextStyle(color: green),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Â© 2026 Universitas Andalas',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
