import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/repositories/community_repository.dart';
import 'package:unand_space/repositories/http_community_repository.dart';
import 'package:unand_space/repositories/http_report_repository.dart';
import 'package:unand_space/repositories/report_repository.dart';
import 'package:unand_space/presentation/viewmodels/community_membership_view_model.dart';
import 'package:unand_space/presentation/viewmodels/hidden_content_view_model.dart';
import 'package:unand_space/presentation/viewmodels/my_reports_view_model.dart';
import 'package:unand_space/presentation/viewmodels/notification_view_model.dart';
import 'package:unand_space/presentation/viewmodels/profile_view_model.dart';
import 'package:unand_space/presentation/viewmodels/theme_view_model.dart';

import 'notification_service.dart';
import 'firebase_options.dart';
import 'services/app_session.dart';

import 'package:unand_space/config/routing/app_routes.dart';
import 'package:unand_space/core/theme/app_theme.dart';

/// Dipakai untuk membuka halaman dari luar widget tree, yaitu saat pengguna
/// mengetuk notifikasi di bilah notifikasi HP.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  await NotificationService.init(
    navigatorKey: appNavigatorKey,
    onTap: (_) {
      appNavigatorKey.currentState?.pushNamed(AppRoutes.notification);
    },
  );

  runApp(const UnandSpaceApp());
}

/// Lebar maksimum seluruh aplikasi di layar lebar (web).
const double _kAppMaxWidth = 1280;

/// Lebar layar mulai dari mana tampilan diperbesar.
const double _kWideScreenWidth = 900;

/// Skala teks pada layar lebar.
const double _kWideTextScale = 1.15;

/// Membungkus semua halaman dengan lebar maksimum yang responsif.
Widget _responsiveShell(BuildContext context, Widget? child) {
  final mq = MediaQuery.of(context);
  final wide = mq.size.width >= _kWideScreenWidth;

  return ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth < _kAppMaxWidth
            ? box.maxWidth
            : _kAppMaxWidth;

        return Center(
          child: SizedBox(
            width: width,
            height: box.maxHeight,
            child: MediaQuery(
              data: wide
                  ? mq.copyWith(
                      textScaler: const TextScaler.linear(_kWideTextScale),
                    )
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
    // Tema berada di luar sesi supaya pilihan gelap/terang tidak hilang saat
    // logout. Semua provider lain dibangun ulang setiap sesi berganti.
    return ChangeNotifierProvider<ThemeViewModel>(
      create: (_) => ThemeViewModel(),
      child: ValueListenableBuilder<int>(
        valueListenable: AppSession.generation,
        builder: (context, generation, _) => KeyedSubtree(
          key: ValueKey<int>(generation),
          child: MultiProvider(
            providers: [
              // Modul komunitas.
              Provider<CommunityRepository>(
                create: (_) => HttpCommunityRepository(),
              ),

              // Status keanggotaan komunitas.
              ChangeNotifierProvider<CommunityMembershipViewModel>(
                create: (_) => CommunityMembershipViewModel(),
              ),

              // Modul laporan konten dan Laporan Saya.
              Provider<ReportRepository>(
                create: (_) => reportRepository ?? HttpReportRepository(),
              ),

              ChangeNotifierProvider<MyReportsViewModel>(
                create: (context) =>
                    MyReportsViewModel(context.read<ReportRepository>()),
              ),

              // Notifikasi dan profil.
              ChangeNotifierProvider<NotificationViewModel>(
                // Polling berkala (NFR-09): notifikasi baru dimunculkan sebagai
                // notifikasi sistem di atas layar HP.
                create: (context) => NotificationViewModel()..startPolling(),
              ),

              ChangeNotifierProvider<ProfileViewModel>(
                create: (_) => ProfileViewModel(),
              ),

              // Utas dan komentar yang disembunyikan pengguna.
              ChangeNotifierProvider<HiddenContentViewModel>(
                create: (_) => HiddenContentViewModel(),
              ),
            ],
            child: Consumer<ThemeViewModel>(
              builder: (context, themeVM, _) {
                return MaterialApp(
                  title: 'UnandSpace',
                  debugShowCheckedModeBanner: false,
                  navigatorKey: appNavigatorKey,

                  // Tema global aplikasi.
                  theme: AppTheme.light,
                  darkTheme: AppTheme.dark,
                  themeMode: themeVM.themeMode,

                  initialRoute: AppRoutes.login,
                  onGenerateRoute: AppRoutes.onGenerateRoute,
                  onUnknownRoute: AppRoutes.onUnknownRoute,

                  // Layout responsif sekaligus mengikuti warna tema aktif.
                  builder: _responsiveShell,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
