/// Hasil membaca tautan seperti unandspace://utas/123.
class DeepLink {
  final String type; // utas | komunitas | profil
  final String id;
  const DeepLink(this.type, this.id);

  static DeepLink? parse(Uri uri) {
    if (uri.scheme != 'unandspace') return null;
    final type = uri.host;
    final id = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
    if (id.isEmpty) return null;
    if (type != 'utas' && type != 'komunitas' && type != 'profil') return null;
    return DeepLink(type, id);
  }
}