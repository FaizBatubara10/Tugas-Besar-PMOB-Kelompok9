import 'dart:convert';

import 'package:unand_space/presentation/viewmodels/profile_view_model.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:unand_space/models/account_profile.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/core/utils/validators.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/core/utils/image_source.dart';
import 'package:unand_space/core/utils/photo_compressor.dart';

/// Layar edit profil — mengembalikan [AccountProfile] yang sudah diperbarui
/// saat pengguna menekan "Simpan Perubahan".
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.initial});

  final AccountProfile initial;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const int _bioMaxChars = 160;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _linkedinCtrl;
  late bool _hideYear;
  String? _avatarPath;
  bool _saving = false;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _nameCtrl = TextEditingController(text: p.fullName);
    _usernameCtrl = TextEditingController(text: p.username);
    _bioCtrl = TextEditingController(text: p.bio);
    _linkedinCtrl = TextEditingController(text: p.linkedinUrl);
    _hideYear = p.hideYearFromPublic;
    _avatarPath = p.avatarAsset;

    _bioCtrl.addListener(() => setState(() {}));
  }

  Future<void> _pickAvatar(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: kIsWeb ? null : 1600,
        maxHeight: kIsWeb ? null : 1600,
        imageQuality: kIsWeb ? null : 90,
      );
      if (file == null || !mounted) return;
      final rawBytes = await file.readAsBytes();
      if (rawBytes.length > 5 * 1024 * 1024) {
        if (!mounted) return;
        _showError('Ukuran foto maksimal 5 MB.');
        return;
      }
      final processedBytes = await compressAvatarPhoto(rawBytes);
      if (!mounted) return;
      final dataUri = 'data:image/jpeg;base64,${base64Encode(processedBytes)}';
      setState(() => _avatarPath = dataUri);
    } catch (_) {
      if (!mounted) return;
      _showError('Tidak dapat mengakses kamera/galeri.');
    }
  }

  void _removeAvatar() {
    setState(() => _avatarPath = null);
  }

  void _showAvatarOptionsSheet() {
    final hasPhoto = _avatarPath != null && _avatarPath!.trim().isNotEmpty;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Foto Profil',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            ListTile(
              leading: Icon(
                Icons.photo_library_outlined,
                color: context.adaptivePrimary,
              ),
              title: const Text(
                'Pilih dari Galeri',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickAvatar(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: Icon(
                Icons.photo_camera_outlined,
                color: context.adaptivePrimary,
              ),
              title: const Text(
                'Ambil Foto Kamera',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickAvatar(ImageSource.camera);
              },
            ),
            if (hasPhoto)
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: context.adaptiveError,
                ),
                title: Text(
                  'Hapus Foto Profil',
                  style: TextStyle(
                    color: context.adaptiveError,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _removeAvatar();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    _linkedinCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    // Validasi sederhana
    if (_nameCtrl.text.trim().isEmpty) {
      _showError('Nama lengkap tidak boleh kosong.');
      return;
    }
    final usernameError = Validators.username(_usernameCtrl.text);
    if (usernameError != null) {
      _showError(usernameError);
      return;
    }

    setState(() => _saving = true);

    final updated = widget.initial.copyWith(
      fullName: _nameCtrl.text.trim(),
      username: _usernameCtrl.text.trim().toLowerCase(),
      bio: _bioCtrl.text.trim(),
      linkedinUrl: _linkedinCtrl.text.trim(),
      hideYearFromPublic: _hideYear,
      avatarAsset: _avatarPath,
      clearAvatar: _avatarPath == null,
    );

    try {
      final saved =
          await context.read<ProfileViewModel>().saveToServer(updated);
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showError(e.toString());
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ));
  }

   @override
  Widget build(BuildContext context) {
    return FaizThemed(
      child: Builder(
        builder: _buildThemed,
      ),
    );
  }

  Widget _buildThemed(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = widget.initial;

    return Scaffold(
      // Warna latar mengikuti tema aktif (terang/gelap), tidak dipaksa hitam.
      backgroundColor: context.adaptiveBackground,
      appBar: AppBar(
        backgroundColor: context.adaptiveBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Edit Profil',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: context.adaptiveTextPrimary,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: context.adaptiveTextPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ResponsiveCenter(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // ─── Avatar ───────────────────────────────────────────────────────
          Center(
            child: Column(
              children: [
                GestureDetector(
                  onTap: _showAvatarOptionsSheet,
                  child: Stack(
                    children: [
                      Builder(
                        builder: (context) {
                          final avatarProvider = imageProviderFor(_avatarPath);
                          return CircleAvatar(
                            radius: 44,
                            backgroundColor: context.adaptivePrimaryContainer,
                            backgroundImage: avatarProvider,
                            child: avatarProvider != null
                                ? null
                                : Icon(
                                    Icons.person,
                                    size: 44,
                                    color: context.adaptivePrimary,
                                  ),
                          );
                        },
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: context.adaptivePrimary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: context.adaptiveBackground,
                              width: 2,
                            ),
                          ),
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            Icons.camera_alt,
                            size: 16,
                            color: context.adaptiveOnPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: _showAvatarOptionsSheet,
                      icon: Icon(
                        Icons.photo_camera_outlined,
                        size: 16,
                        color: context.adaptivePrimary,
                      ),
                      label: Text(
                        _avatarPath != null && _avatarPath!.trim().isNotEmpty
                            ? 'Ganti Foto'
                            : 'Ubah Foto Profil',
                        style: text.bodySmall?.copyWith(
                          color: context.adaptivePrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_avatarPath != null &&
                        _avatarPath!.trim().isNotEmpty) ...[
                      const SizedBox(width: 4),
                      TextButton.icon(
                        onPressed: _removeAvatar,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: context.adaptiveError,
                        ),
                        label: Text(
                          'Hapus Foto',
                          style: text.bodySmall?.copyWith(
                            color: context.adaptiveError,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  'JPG, PNG atau WebP (Maks. 5MB)',
                  style: text.labelSmall?.copyWith(
                    color: context.adaptiveTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ─── Nama Lengkap ─────────────────────────────────────────────────
          _SectionLabel(text: text, label: 'NAMA LENGKAP'),
          const SizedBox(height: 6),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Nama lengkap'),
          ),
          const SizedBox(height: 16),

          // ─── Username ─────────────────────────────────────────────────────
          _SectionLabel(text: text, label: 'USERNAME / HANDLE'),
          const SizedBox(height: 6),
          TextField(
            controller: _usernameCtrl,
            decoration: InputDecoration(
              hintText: 'username',
              prefixText: '@ ',
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _usernameCtrl,
                builder: (_, val, _) => val.text.isNotEmpty
                    ? Icon(Icons.check_circle,
                        color: context.adaptivePrimary)
                    : const SizedBox.shrink(),
              ),
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                  RegExp(r'[a-zA-Z0-9_\.]')),
            ],
          ),
          const SizedBox(height: 16),

          // ─── Bio ─────────────────────────────────────────────────────────
          _SectionLabel(text: text, label: 'BIO / DESKRIPSI DIRI'),
          const SizedBox(height: 6),
          TextField(
            controller: _bioCtrl,
            maxLines: 4,
            maxLength: _bioMaxChars,
            buildCounter: (_, {required currentLength, required isFocused, maxLength}) =>
                Text(
                  '$currentLength/${maxLength ?? _bioMaxChars}',
                  style: text.labelSmall
                      ?.copyWith(color: context.adaptiveTextSecondary),
                ),
            decoration: const InputDecoration(
              hintText: 'Ceritakan sedikit tentang dirimu...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),

          // ─── Jurusan & Angkatan (locked) ──────────────────────────────────
          _SectionLabel(
            text: text,
            label: 'JURUSAN & ANGKATAN',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified, size: 14, color: context.adaptivePrimary),
                const SizedBox(width: 4),
                Text('Terverifikasi SIA',
                    style: text.labelSmall?.copyWith(
                        color: context.adaptivePrimary,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: context.adaptiveSurfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.adaptiveBorder),
            ),
            child: Row(
              children: [
                Icon(Icons.school_outlined,
                    size: 18, color: context.adaptivePrimary),
                const SizedBox(width: 8),
                Text(p.yearLabel,
                    style: text.bodyMedium
                        ?.copyWith(color: context.adaptiveTextSecondary)),
                const Spacer(),
                Icon(Icons.lock_outline,
                    size: 16, color: context.adaptiveTextSecondary),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.isDarkMode
                  ? AppColors.darkPrimaryContainer.withValues(alpha: 0.45)
                  : const Color(0xFFEFF7F3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline,
                    size: 15, color: context.adaptivePrimary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          UserProfile.current.email.isNotEmpty
                              ? UserProfile.current.email
                              : '${p.username}@student.unand.ac.id',
                          style: text.labelSmall?.copyWith(
                              color: context.adaptivePrimary,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        'Data terintegrasi otomatis dengan akun SIA Unand. '
                        'Hubungi bagian akademik fakultas untuk pembaruan '
                        'program studi.',
                        style: text.labelSmall
                            ?.copyWith(color: context.adaptiveTextSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ─── LinkedIn ─────────────────────────────────────────────────────
          _SectionLabel(
              text: text, label: 'TAUTAN PROFIL LINKEDIN (OPSIONAL)'),
          const SizedBox(height: 6),
          TextField(
            controller: _linkedinCtrl,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              prefixIcon:
                  Icon(Icons.link, size: 18, color: context.adaptivePrimary),
              hintText: 'linkedin.com/in/username',
            ),
          ),
          const SizedBox(height: 24),

          // ─── Privasi ─────────────────────────────────────────────────────
          const _SectionDivider(),
          const SizedBox(height: 16),
          Text('Privasi & Akses Komunitas',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sembunyikan Angkatan di Profil Publik',
                        style: text.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      'Tahun masuk hanya akan terlihat oleh rekan seangkatan dan dosen.',
                      style: text.bodySmall
                          ?.copyWith(color: context.adaptiveTextSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch(
                value: _hideYear,
                activeThumbColor: context.adaptiveOnPrimary,
                activeTrackColor: context.adaptivePrimary,
                onChanged: (v) => setState(() => _hideYear = v),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ─── Panduan ─────────────────────────────────────────────────────
          InkWell(
            onTap: () {},
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.adaptiveSurfaceAlt,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: context.adaptivePrimaryContainer,
                    child: Icon(Icons.shield_outlined,
                        size: 18, color: context.adaptivePrimary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Panduan Profil UnandConnect',
                            style: text.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                        Text(
                          'Gunakan nama serta foto profil yang sopan sesuai etika kampus.',
                          style: text.bodySmall?.copyWith(
                              color: context.adaptiveTextSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right,
                      color: context.adaptiveTextSecondary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          // ─── Tombol Simpan ────────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: context.adaptivePrimary,
                foregroundColor: context.adaptiveOnPrimary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _saving ? null : _simpan,
              icon: _saving
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.adaptiveOnPrimary))
                  : const Icon(Icons.save_outlined, size: 18),
              label:
                  Text(_saving ? 'Menyimpan...' : 'Simpan Perubahan',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Batalkan',
                  style: TextStyle(color: context.adaptiveTextSecondary)),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

// ─────────────────────────── Helper widgets ──────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(
      {required this.text, required this.label, this.trailing});
  final TextTheme text;
  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label,
            style: text.labelSmall?.copyWith(
                color: context.adaptiveTextSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4)),
        if (trailing != null) ...[const Spacer(), trailing!],
      ],
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(color: context.adaptiveBorder, thickness: 1, height: 1);
  }
}
