import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/user_profile.dart';
import 'api_service.dart';
import 'token_store.dart';

/// Sesi login aplikasi.
///
/// Saat keluar (logout), semua data milik akun sebelumnya harus dibuang:
/// token, profil, cache utas/komentar, serta seluruh ViewModel
/// (profil, notifikasi, laporan saya, dst). ViewModel dibuang dengan
/// mengganti [generation]; `main.dart` membangun ulang seluruh provider
/// setiap kali nilainya berubah.
class AppSession {
  AppSession._();

  static final ValueNotifier<int> generation = ValueNotifier<int>(0);

  static void signOut() {
    ApiService.instance.setToken(null);
    unawaited(TokenStore.clear());
    UserProfile.current = UserProfile.demo;
    ThreadRepository.instance.reset();
    generation.value++;
  }
}
