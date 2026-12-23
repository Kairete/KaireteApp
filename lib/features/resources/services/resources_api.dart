import 'package:kairete/core/api/app_api.dart';
import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';
import 'package:kairete/core/api/xenforo_api.dart';
import 'package:kairete/core/utils/json_parse.dart';

typedef ResourceJson = Map<String, dynamic>;

class ResourcePageData {
  const ResourcePageData(this.items, this.lastPage);
  final List<ResourceJson> items;
  final int lastPage;
}

class ProfileReviewsData {
  const ProfileReviewsData(this.items, this.nextCursor);
  final List<OmnifeedItem> items;
  final int nextCursor;
}

class ResourcesApi {
  Future<ProfileReviewsData> profileReviews(int userId, {
    required bool received, int after = 0,
  }) async {
    final json = await _get('api/newsfeed/resource-profile-reviews', query: {
      'id': userId, 'kind': received ? 'received' : 'given', 'after': after,
    });
    final items = rows(json['newsfeedItems']).map(OmnifeedItem.fromFeedJson)
      .where((item) => item.resolvedContentType == 'resource_review' &&
          item.resourceData != null).toList();
    final cursor = JsonParse.intValue(json['next_cursor']);
    return ProfileReviewsData(items, cursor > 0 && (after == 0 || cursor < after) ? cursor : 0);
  }

  Future<ResourceJson> _get(String path, {ResourceJson? query}) async {
    await AppApi.instance.applySession();
    final data = await AppApi.instance.xenforo.get(path, query: query);
    final error = XenforoApi.firstErrorMessage(data);
    if (error != null) throw StateError(error);
    return data;
  }

  Future<void> createReview(int resourceId, int rating, String message) async {
    await AppApi.instance.applySession();
    final data = await AppApi.instance.xenforo.post('api/resource-reviews/', body: {
      'resource_id': resourceId, 'rating': rating, 'message': message,
    });
    final error = XenforoApi.firstErrorMessage(data);
    if (error != null || data['success'] != true) {
      throw StateError(error ?? 'Invio non confermato.');
    }
  }

  static List<ResourceJson> rows(dynamic value) {
    if (value is List) {
      return value.whereType<Map>().map((e) => ResourceJson.from(e)).toList();
    }
    if (value is Map) {
      return value.values.whereType<Map>().map((e) => ResourceJson.from(e)).toList();
    }
    throw StateError('Risposta del server non valida.');
  }

  static ResourcePageData page(ResourceJson json, String key, int current) {
    final pagination = json['pagination'];
    final last = pagination is Map
        ? JsonParse.intValue(pagination['last_page'], fallback: current)
        : current;
    return ResourcePageData(rows(json[key]), last < current ? current : last);
  }

  Future<List<ResourceJson>> categories() async {
    final data = await _get('api/resource-categories/flattened');
    return rows(data['categories'] ?? data['resource_categories'])
        .where((r) => JsonParse.intValue(r['resource_category_id']) > 0)
        .toList();
  }

  Future<ResourcePageData> list({int category = 0, int pageNumber = 1,
      String order = 'last_update'}) async {
    final path = category == 0 ? 'api/resources/' :
        'api/resource-categories/$category/resources';
    return page(await _get(path, query: {
      'page': pageNumber, 'order': order, 'direction': 'desc'
    }), 'resources', pageNumber);
  }

  Future<ResourceJson> detail(int id) async {
    final response = await _get('api/resources/$id/');
    final raw = response['resource'];
    if (raw is! Map || JsonParse.intValue(raw['resource_id']) != id) {
      throw StateError('Risorsa non disponibile.');
    }
    return ResourceJson.from(raw);
  }

  Future<ResourceJson> review(int resourceId, int reviewId) async {
    final data = await _get('api/resource-reviews/$reviewId/');
    final raw = data['review'];
    if (raw is! Map ||
        JsonParse.intValue(raw['resource_rating_id']) != reviewId ||
        JsonParse.intValue(raw['resource_id'] ??
          (raw['Resource'] is Map ? raw['Resource']['resource_id'] : null)) != resourceId) {
      throw StateError('Recensione non disponibile.');
    }
    return ResourceJson.from(raw);
  }

  Future<ResourcePageData> updates(int id, int pageNumber) async =>
      page(await _get('api/resources/$id/updates', query: {'page': pageNumber}),
          'updates', pageNumber);

  Future<ResourcePageData> reviews(int id, int pageNumber) async =>
      page(await _get('api/resources/$id/reviews', query: {'page': pageNumber}),
          'reviews', pageNumber);
}

