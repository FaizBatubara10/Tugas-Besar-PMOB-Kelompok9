import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/repositories/community_repository.dart';
import 'package:unand_space/repositories/in_memory_community_repository.dart';
import 'package:unand_space/repositories/report_repository.dart';
import 'package:unand_space/viewmodels/community_membership_view_model.dart';
import 'package:unand_space/viewmodels/hidden_content_view_model.dart';
import 'package:unand_space/viewmodels/my_reports_view_model.dart';
import 'package:unand_space/viewmodels/notification_view_model.dart';
import 'package:unand_space/viewmodels/profile_view_model.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

void main() => runApp(const UnandSpaceApp());

/// Lebar maksimum seluruh aplikasi di layar lebar (web).
const double _kAppMaxWidth = 1280;

/// Lebar layar mulai dari mana tampilan diperbesar.
const double _kWideScreenWidth = 900;

/// Skala teks pada layar lebar.
const double _kWideTextScale = 1.15;

/// Membungkus semua halaman: konten di tengah dengan lebar maksimum, dan
/// teks sedikit diperbesar di layar lebar. Di ponsel tidak ada yang berubah.
Widget _responsiveShell(BuildContext context, Widget? child) {
  final mq = MediaQuery.of(context);
  final wide = mq.size.width >= _kWideScreenWidth;
  return ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: LayoutBuilder(
      builder: (context, box) {
        final width =
            box.maxWidth < _kAppMaxWidth ? box.maxWidth : _kAppMaxWidth;
        return Center(
          child: SizedBox(
            width: width,
            height: box.maxHeight,
            child: MediaQuery(
              data: wide
                  ? mq.copyWith(
                      textScaler: const TextScaler.linear(_kWideTextScale))
                  : mq,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
    ),
  );
}

class UnandSpaceApp extends StatelessWidget {
  const UnandSpaceApp({super.key, this.reportRepository});

  /// Boleh diganti saat pengujian; default memakai data demo.
  final ReportRepository? reportRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Modul komunitas (FR-01, FR-09 s.d. FR-11)
        Provider<CommunityRepository>(
          create: (_) => InMemoryCommunityRepository(),
        ),
        // Status gabung/keluar komunitas pengguna
        ChangeNotifierProvider<CommunityMembershipViewModel>(
          create: (_) => CommunityMembershipViewModel(),
        ),
        // Modul laporan konten (FR-04) dan "Laporan Saya"
        Provider<ReportRepository>(
          create: (_) => reportRepository ?? InMemoryReportRepository(),
        ),
        ChangeNotifierProvider<MyReportsViewModel>(
          create: (context) =>
              MyReportsViewModel(context.read<ReportRepository>()),
        ),
        // Notifikasi dan profil
        ChangeNotifierProvider<NotificationViewModel>(
          create: (context) =>
              NotificationViewModel(context.read<ReportRepository>()),
        ),
        ChangeNotifierProvider<ProfileViewModel>(
          create: (_) => ProfileViewModel(),
        ),
        // Utas dan komentar yang disembunyikan pengguna
        ChangeNotifierProvider<HiddenContentViewModel>(
          create: (_) => HiddenContentViewModel(),
        ),
      ],
      child: MaterialApp(
        title: 'UnandSpace',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.home,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        onUnknownRoute: AppRoutes.onUnknownRoute,
        builder: _responsiveShell,
      ),
    );
  }
}