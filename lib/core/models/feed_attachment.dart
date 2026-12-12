import 'package:kairete/core/utils/api_url.dart';

class FeedAttachment {
  const FeedAttachment({
    this.thumbnailUrl,
    this.directUrl,
    this.filename,
    this.mimeType,
  });

  final String? thumbnailUrl;
  final String? directUrl;
  final String? filename;
  final String? mimeType;

  static bool isAudioName(String? value) => RegExp(r'\.(mp3|m4a|wav|ogg|opus|aac|flac)(?:$|[?#])', caseSensitive: false).hasMatch(value ?? '');

  bool get isAudio => (mimeType?.toLowerCase().startsWith('audio/') ?? false) || isAudioName(filename) || isAudioName(directUrl);
  String? get audioUrl {
    final url = ApiUrl.resolve(directUrl);
    return isAudio && url.isNotEmpty ? url : null;
  }

  static bool isVideoName(String? value) => RegExp(r'\.(mp4|mov|m4v|webm|mkv|3gp|avi)(?:$|[?#])', caseSensitive: false).hasMatch(value ?? '');
  bool get isVideo => (mimeType?.toLowerCase().startsWith('video/') ?? false) || isVideoName(filename) || isVideoName(directUrl);
  String? get videoUrl {
    final url = ApiUrl.resolve(directUrl);
    return isVideo && url.isNotEmpty ? url : null;
  }

  String? get displayImageUrl {
    if (isAudio || isVideo) return null;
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
          directUrl: (map['direct_url'] ?? map['download_url'] ?? map['url'])?.toString(),
          filename: (map['filename'] ?? map['file_name'])?.toString(),
          mimeType: (map['mime_type'] ?? map['content_type'])?.toString(),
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
