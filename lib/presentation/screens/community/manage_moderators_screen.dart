import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/models/community.dart';
import 'package:unand_space/repositories/community_repository.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/theme/app_spacing.dart';
import 'package:unand_space/core/theme/app_text_styles.dart';
import 'package:unand_space/presentation/viewmodels/moderators_provider.dart';
import 'package:unand_space/presentation/widgets/community/community_text_field.dart';
import 'package:unand_space/presentation/widgets/community/feedback_dialog.dart';
import 'package:unand_space/presentation/widgets/community/revoke_moderator_dialog.dart';

String _initial(String name) =>
    name.trim().isEmpty ? '?' : name.trim().substring(0, 1).toUpperCase();

/// Dibuka dari menu titik tiga "Kelola Moderator" (hanya pembuat).
class ManageModeratorsScreen extends StatelessWidget {
  const ManageModeratorsScreen({super.key, required this.community});

  final Community community;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => ModeratorsProvider(
        repository: ctx.read<CommunityRepository>(),
        communityId: community.id,
      ),
      child: const _ManageView(),
    );
  }
}

class _ManageView extends StatefulWidget {
  const _ManageView();

  @override
  State<_ManageView> createState() => _ManageViewState();
}

class _ManageViewState extends State<_ManageView> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _select(UserSuggestion user) {
    context.read<ModeratorsProvider>().select(user);
    _input.text = user.fullName;
    _input.selection = TextSelection.collapsed(offset: user.fullName.length);
    FocusScope.of(context).unfocus();
  }

  Future<void> _appoint() async {
    final p = context.read<ModeratorsProvider>();
    final ok = await p.appoint();
    if (!mounted) return;
    if (ok) {
      _input.clear();
      await FeedbackDialog.success(
        context,
        title: 'Moderator ditunjuk',
        message: 'Moderator baru berhasil ditambahkan.',
      );
    } else if (p.actionError != null) {
      await FeedbackDialog.error(
        context,
        title: 'Gagal menunjuk moderator',
        message: p.actionError!,
      );
    }
  }

  Future<void> _revoke(Moderator m) async {
    final p = context.read<ModeratorsProvider>();
    final confirmed = await RevokeModeratorDialog.show(context, name: m.name);
    if (!confirmed || !mounted) return;
    final done = await p.revoke(m);
    if (!mounted) return;
    if (done) {
      await FeedbackDialog.success(
        context,
        title: 'Moderator dicabut',
        message: '${m.name} tidak lagi menjadi moderator.',
      );
    } else {
      await FeedbackDialog.error(
        context,
        title: 'Gagal mencabut moderator',
        message: p.actionError ?? 'Terjadi kesalahan. Coba lagi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ModeratorsProvider>();
    final showBox =
        p.selected == null &&
        (p.isSearching ||
            p.searchError != null ||
            p.suggestions.isNotEmpty ||
            p.showNoResult);

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      appBar: AppBar(
        backgroundColor: context.adaptiveBackground,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 1,
        title: const Text('Kelola Moderator', style: AppTextStyles.appBarTitle),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                CommunityTextField(
                  label: 'Tunjuk Moderator Baru',
                  controller: _input,
                  onChanged: p.onQueryChanged,
                  maxLength: 50,
                  hint: 'Ketik nama pengguna, contoh: de',
                  helper:
                      'Moderator dapat menyematkan utas dan memproses laporan.',
                  errorText: p.identifierError,
                ),
                if (showBox) _SuggestionBox(onSelect: _select),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: (p.isBusy || p.selected == null)
                        ? null
                        : _appoint,
                    style: FilledButton.styleFrom(
                      backgroundColor: context.adaptivePrimary,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.lg,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                      ),
                    ),
                    child: p.isBusy
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.adaptiveOnPrimary,
                            ),
                          )
                        : const Text(
                            'Tunjuk Moderator',
                            style: AppTextStyles.button,
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Tim Moderator (${p.moderators.length})',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: context.adaptiveTextPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (p.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (p.loadError != null)
                  Column(
                    children: [
                      Text(p.loadError!, style: AppTextStyles.body(context)),
                      TextButton(
                        onPressed: p.load,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  )
                else
                  for (final m in p.moderators)
                    _ModeratorTile(moderator: m, onRevoke: () => _revoke(m)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak saran yang muncul tepat di bawah kolom pencarian.
class _SuggestionBox extends StatelessWidget {
  const _SuggestionBox({required this.onSelect});

  final ValueChanged<UserSuggestion> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ModeratorsProvider>();

    Widget content;
    if (p.isSearching) {
      content = Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: AppSpacing.md),
            Text('Mencari pengguna...', style: AppTextStyles.helper(context)),
          ],
        ),
      );
    } else if (p.searchError != null) {
      content = Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(p.searchError!, style: AppTextStyles.helper(context)),
      );
    } else if (p.suggestions.isEmpty) {
      content = Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          'Pengguna tidak ditemukan',
          style: AppTextStyles.helper(context),
        ),
      );
    } else {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final u in p.suggestions)
            InkWell(
              onTap: () => onSelect(u),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: context.adaptiveSurfaceAlt,
                      foregroundColor: context.adaptivePrimary,
                      child: Text(_initial(u.fullName)),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        u.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.fieldLabel,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: context.adaptiveBorder),
      ),
      child: content,
    );
  }
}

class _ModeratorTile extends StatelessWidget {
  const _ModeratorTile({required this.moderator, required this.onRevoke});

  final Moderator moderator;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final busy = context.select<ModeratorsProvider, bool>((p) => p.isBusy);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: context.adaptiveBorder),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: context.adaptiveSurfaceAlt,
            foregroundColor: context.adaptivePrimary,
            child: Text(_initial(moderator.name)),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  moderator.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.fieldLabel,
                ),
                Text(
                  moderator.isCreator ? 'Pembuat komunitas' : 'Moderator',
                  style: AppTextStyles.helper(context),
                ),
              ],
            ),
          ),
          if (!moderator.isCreator)
            IconButton(
              tooltip: 'Cabut moderator',
              onPressed: busy ? null : onRevoke,
              icon: Icon(
                Icons.person_remove_outlined,
                color: context.adaptiveError,
              ),
            ),
        ],
      ),
    );
  }
}
