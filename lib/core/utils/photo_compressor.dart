import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import 'package:unand_space/core/utils/validators.dart';

Future<Uint8List> compressPhoto(Uint8List bytes) {
  return compute(_compressPhoto, bytes);
}

/// Mengompres foto profil sekaligus menerapkan orientasi EXIF (`bakeOrientation`)
/// agar foto dari kamera baik posisi potret (portrait) maupun lanskap (landscape)
/// tampil tegak dengan rasio proporsional dan tidak miring 90 derajat.
Future<Uint8List> compressAvatarPhoto(Uint8List bytes) {
  return compute(_compressAvatarPhoto, bytes);
}

Uint8List _compressAvatarPhoto(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    return bytes;
  }

  // Pastikan orientasi EXIF kamera (potret / lanskap) diterapkan dengan benar
  var oriented = img.bakeOrientation(decoded);

  // Perkecil sisi terpanjang ke maks 420px dengan tetap mempertahankan
  // proporsi asli (potret maupun lanskap)
  const maxSide = 420;
  if (oriented.width > maxSide || oriented.height > maxSide) {
    if (oriented.width >= oriented.height) {
      oriented = img.copyResize(oriented, width: maxSide);
    } else {
      oriented = img.copyResize(oriented, height: maxSide);
    }
  }

  return Uint8List.fromList(img.encodeJpg(oriented, quality: 75));
}

Uint8List _compressPhoto(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Data foto tidak dapat dibaca.');
  }

  var current = img.bakeOrientation(decoded);
  const qualities = [85, 75, 65, 55, 45, 35];

  while (true) {
    for (final quality in qualities) {
      final compressed = img.encodeJpg(current, quality: quality);
      if (compressed.length <= Validators.maxPhotoBytes) {
        return Uint8List.fromList(compressed);
      }
    }

    if (current.width <= 320 && current.height <= 320) {
      throw StateError('Foto tidak dapat dikompresi hingga batas ukuran.');
    }

    final scale = current.width >= current.height
        ? 320 / current.width
        : 320 / current.height;
    current = img.copyResize(
      current,
      width: (current.width * scale).round(),
      height: (current.height * scale).round(),
    );
  }
}
