import 'package:kairete/config/app_config.dart';
import 'package:kairete/core/api/app_api.dart';
import 'package:kairete/core/api/xenforo_api.dart';
import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';

class ResourceMobileService {
  XenforoApi get _api => AppApi.instance.xenforo;
  Future<Map<String, dynamic>> get(String action, Map<String, dynamic> query) async {
    await AppApi.instance.applySession();
    final json = await _api.get('api/newsfeed/$action', query: query);
    final error = XenforoApi.firstErrorMessage(json);
    if (error != null) throw StateError(error);
    return json;
  }
  Future<Map<String, dynamic>> post(String action, Map<String, dynamic> body) async {
    await AppApi.instance.applySession();
    final json = await _api.post('api/newsfeed/$action', body: body);
    final error = XenforoApi.firstErrorMessage(json);
    if (error != null) throw StateError(error);
    if (json['success'] != true) throw StateError('Operazione non confermata.');
    return json;
  }
  List<OmnifeedItem> items(Map<String, dynamic> json) =>
      (json['newsfeedItems'] as List? ?? const []).whereType<Map>()
          .map((row) => OmnifeedItem.fromFeedJson(Map<String, dynamic>.from(row)))
          .toList();
  Future<Map<String, dynamic>> profileTabs(int userId) async {
    if (AppConfig.isTenantApp) return {};
    final json = await get('resource-profile', {'id': userId, 'kind': 'tabs'});
    return Map<String, dynamic>.from(json['tabs'] as Map);
  }
  Future<Map<String, dynamic>> profilePage(int userId, String kind, int page) =>
      get('resource-profile', {'id': userId, 'kind': kind, 'page': page, 'limit': 20});
  Future<Map<int, OmnifeedItem>> forumResources(List<int> ids) async {
    if (AppConfig.isTenantApp || ids.isEmpty) return {};
    final json = await get('resource-forum', {'thread_ids': ids.join(',')});
    return {
      for (final item in items(json))
        if ((item.resourceData?.discussionThreadId ?? 0) > 0)
          item.resourceData!.discussionThreadId: item,
    };
  }
}
