import 'package:unand_space/models/community.dart';

/// Data dummy sudah dipindahkan sepenuhnya ke database MySQL (seed.sql).
/// List ini dikosongkan agar seluruh data komunitas murni diambil dari server/database.
final List<Community> kDummyCommunities = const [];

/// ID komunitas yang diikuti secara lokal (kosong karena sudah diatur via MySQL).
const Set<String> kDummyInitiallyJoinedIds = {};
