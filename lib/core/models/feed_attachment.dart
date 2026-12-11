import 'package:kairete/core/utils/api_url.dart';

class FeedAttachment {
  const FeedAttachment({
    this.thumbnailUrl,
    this.directUrl,
    this.filename,
  });

  final String? thumbnailUrl;
  final String? directUrl;
  final String? filename;

  static bool isAudioName(String? value) => RegExp(r'\.(mp3|m4a|wav|ogg|opus|aac|flac)(?:$|[?#])', caseSensitive: false).hasMatch(value ?? '');

  bool get isAudio => isAudioName(filename) || isAudioName(directUrl);
  String? get audioUrl {
    final url = ApiUrl.resolve(directUrl);
    return isAudio && url.isNotEmpty ? url : null;
  }

  String? get displayImageUrl {
    if (isAudio) return null;
    final thumb = ApiUrl.resolve(thumbnailUrl);
    if (thumb.isNotEmpty) return thumb;
    final direct = ApiUrl.resolve(directUrl);
    if (direct.isNotEmpty) return direct;
    return null;
  }

  static List<FeedAttachment> parseList(dynamic raw) {
    if (raw is! List) return const [];
    final out = <FeedAttachment>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      out.add(
        FeedAttachment(
          thumbnailUrl: map['thumbnail_url']?.toString(),
          directUrl: map['direct_url']?.toString(),
          filename: map['filename']?.toString(),
        ),
      );
    }
    return out;
  }

  static List<String> imageUrlsFrom(dynamic raw) {
    return parseList(raw)
        .map((a) => a.displayImageUrl)
        .whereType<String>()
        .where((url) => url.isNotEmpty)
        .toList();
  }
}
