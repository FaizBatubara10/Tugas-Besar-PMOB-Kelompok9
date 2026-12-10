import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:unand_space/models/community.dart';
import 'package:unand_space/presentation/viewmodels/community_membership_view_model.dart';

/// Tombol Gabung / Bergabung untuk kartu dan detail komunitas.
///
/// Kalau sudah bergabung, menekan tombol menampilkan konfirmasi keluar.
class CommunityJoinButton extends StatelessWidget {
  const CommunityJoinButton({
    super.key,
    required this.community,
    this.height = 36,
  });

  final Community community;
  final double height;

  Future<void> _onLeave(BuildContext context) async {
    final vm = context.read<CommunityMembershipViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    if (!vm.canLeave(community)) {
      messenger.showSnackBar(const SnackBar(
        content: Text(
            'Pembuat dan moderator tidak bisa keluar dari komunitasnya.'),
        duration: Duration(seconds: 2),
      ));
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari komunitas?'),
        content: Text(
            'Kamu tidak akan lagi menerima kabar dari "${community.name}".'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    vm.leave(community);
    messenger.showSnackBar(SnackBar(
      content: Text('Kamu keluar dari ${community.name}.'),
      duration: const Duration(seconds: 2),
    ));
  }

  void _onJoin(BuildContext context) {
    context.read<CommunityMembershipViewModel>().join(community);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Kamu bergabung ke ${community.name}.'),
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final joined = context.select<CommunityMembershipViewModel, bool>(
        (vm) => vm.isMember(community));
    final color = Theme.of(context).colorScheme.primary;
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));

    return SizedBox(
      height: height,
      child: joined
          ? OutlinedButton.icon(
              onPressed: () => _onLeave(context),
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Bergabung',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color),
                shape: shape,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            )
          : FilledButton(
              onPressed: () => _onJoin(context),
              style: FilledButton.styleFrom(
                shape: shape,
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: const Text('Gabung',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
    );
  }
}