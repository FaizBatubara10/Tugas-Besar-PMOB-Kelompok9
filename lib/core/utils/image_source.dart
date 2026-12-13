import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:unand_space/services/api_service.dart';

ImageProvider? imageProviderFor(String? src) {
  if (src == null || src.trim().isEmpty) return null;
  final trimmed = src.trim();
  if (trimmed.startsWith('data:image')) {
    final commaIdx = trimmed.indexOf(',');
    if (commaIdx >= 0 && commaIdx + 1 < trimmed.length) {
      try {
        final bytes = base64Decode(trimmed.substring(commaIdx + 1));
        return MemoryImage(bytes);
      } catch (_) {
        return null;
      }
    }
  }
  if (trimmed.startsWith('/uploads/')) {
    // Mengikuti server yang sedang dipakai (USB, Wi-Fi, atau web).
    return NetworkImage('${ApiConfig.serverOrigin}$trimmed');
  }
  if (kIsWeb || trimmed.startsWith('http')) return NetworkImage(trimmed);
  return FileImage(File(trimmed));
}