import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:kairete/core/api/app_api.dart';
import 'package:kairete/core/api/xenforo_api.dart';
import 'package:kairete/core/theme/app_theme.dart';
import 'package:kairete/core/utils/json_parse.dart';
import 'package:kairete/features/forum/pages/thread_detail_page.dart';
import 'package:kairete/features/omnifeed/utils/omnifeed_time.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:kairete/config/app_config.dart';
import 'package:kairete/features/resources/services/resource_mobile_service.dart';
import 'package:kairete/features/resources/widgets/resource_reaction_button.dart';
import 'package:kairete/features/resources/widgets/review_conversation.dart';

/// Uses the XFRM REST controllers and the original discussion thread, not
/// a second copy of the resource or its comments.
class ResourceDetailPage extends StatefulWidget {
  const ResourceDetailPage({
    super.key,
    required this.resourceId,
    this.reviewId,
    this.discussionThreadId = 0,
    this.initialReviews = false,
    this.initialComments = false,
    this.downloadUrl,
  });

  final int resourceId;
  final int? reviewId;
  final int discussionThreadId;
  final bool initialReviews;
  final bool initialComments;
  final String? downloadUrl;

  @override
  State<ResourceDetailPage> createState() => _ResourceDetailPageState();
}

class _ResourceDetailPageState extends State<ResourceDetailPage> {
  late Future<Map<String, dynamic>> _resource;
  late Future<Map<String, dynamic>> _reviews;
  int _reviewPage = 1;
  bool _busy = false;
  int? _visitorId;

  XenforoApi get _api => AppApi.instance.xenforo;
  String get _path => 'api/resources/${widget.resourceId}/';

  @override
  void initState() {
    super.initState();
    _resource = _loadResource();
    _reviews = _loadReviews();
  }

  Future<Map<String, dynamic>> _get(String path,
      {Map<String, dynamic>? query}) async {
    await AppApi.instance.applySession();
    final data = await _api.get(path, query: query);
    _check(data);
    return data;
  }

  void _check(Map<String, dynamic> data) {
    final error = XenforoApi.firstErrorMessage(data);
    if (error != null) throw StateError(error);
  }

  Map<String, dynamic> _map(dynamic value) {
    if (value is! Map) throw StateError('Risposta non valida.');
    return Map<String, dynamic>.from(value);
  }

  Future<Map<String, dynamic>> _loadResource() async {
    await AppApi.instance.applySession();
    _visitorId = await AppApi.instance.sessionUserId;
    final response = AppConfig.isTenantApp
        ? await _get(_path)
        : await ResourceMobileService().get('resource-detail', {'resource_id': widget.resourceId});
    final result = _map(response['resource']);
    if (JsonParse.intValue(result['resource_id']) != widget.resourceId) {
      throw StateError('Risorsa non corrispondente.');
    }
    return result;
  }

  Future<Map<String, dynamic>> _loadReviews() async {
    if (widget.reviewId != null) {
      final result = await _get('api/resource-reviews/${widget.reviewId}/');
      final review = _map(result['review']);
      if (JsonParse.intValue(review['resource_id']) != widget.resourceId) {
        throw StateError('Recensione non corrispondente.');
      }
      return {'reviews': [review]};
    }
    return _get('${_path}reviews', query: {'page': _reviewPage});
  }

  void _reload() => setState(() {
    _resource = _loadResource();
    _reviews = _loadReviews();
  });

  String _error(Object? error) => error is DioException
      ? XenforoApi.connectionMessage(error)
      : error is StateError
          ? error.message
          : 'Impossibile caricare il contenuto. Riprova.';

  Future<void> _openDownload(Map<String, dynamic> resource) async {
    final value = resource['current_download_url']?.toString() ??
        resource['download_url']?.toString() ?? widget.downloadUrl;
    final parsed = value == null ? null : Uri.tryParse(value);
    final uri = parsed == null ? null : Uri.parse('https://kairete.net/').resolveUri(parsed);
    if (uri == null || uri.scheme != 'https' ||
        !['kairete.net', 'www.kairete.net'].contains(uri.host) ||
        uri.userInfo.isNotEmpty || (uri.hasPort && uri.port != 443)) {
      _notice('Download non disponibile nell’app.');
      return;
    }
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _notice('Impossibile aprire il download.');
      }
    } catch (_) {
      _notice('Impossibile aprire il download.');
    }
  }

  void _notice(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _compose({Map<String, dynamic>? review}) async {
    final text = TextEditingController();
    var stars = 5;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(review == null ? 'Scrivi una recensione' : 'Rispondi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (review == null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) => IconButton(
                    tooltip: '${i + 1} stelle',
                    onPressed: () => update(() => stars = i + 1),
                    icon: Icon(i < stars ? Icons.star : Icons.star_border,
                        color: Colors.orange),
                  )),
                ),
              TextField(controller: text, autofocus: true, minLines: 3,
                  maxLines: 6, decoration: const InputDecoration(hintText: 'Scrivi…')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false),
                child: const Text('Annulla')),
            TextButton(onPressed: () => Navigator.pop(context, true),
                child: const Text('Invia')),
          ],
        ),
      ),
    );
    final message = text.text.trim();
    text.dispose();
    if (!mounted || accepted != true || message.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await AppApi.instance.applySession();
      final result = await _api.post(
        review == null
            ? 'api/resource-reviews/'
            : 'api/resource-reviews/${review['resource_rating_id']}/author-reply',
        body: {
          if (review == null) ...{
            'resource_id': widget.resourceId,
            'rating': stars,
          },
          'message': message,
        },
      );
      _check(result);
      if (result['success'] != true) throw StateError('Invio non confermato.');
      if (mounted) _reload();
    } catch (e) {
      _notice(_error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _stars(dynamic raw) {
    final value = double.tryParse(raw.toString()) ?? 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) => Icon(
        value >= i + 1 ? Icons.star :
            value >= i + .5 ? Icons.star_half : Icons.star_border,
        size: 15, color: Colors.orange,
      )),
    );
  }

  Widget _reviewTile(Map<String, dynamic> review) {
    final user = review['User'];
    final name = review['is_anonymous'] == true
        ? 'Utente anonimo'
        : user is Map ? user['username']?.toString() ?? 'Utente' : 'Utente';
    final answer = review['author_response']?.toString() ?? '';
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: TextStyle(color: AppTheme.brandPrimary,
                fontWeight: FontWeight.w600)),
            Wrap(spacing: 5, crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(formatOmnifeedCardDate(JsonParse.intOrNull(review['rating_date'])),
                    style: const TextStyle(fontSize: 11)),
                _stars(review['rating']),
                Text(review['version_string']?.toString() ?? '',
                    style: const TextStyle(fontSize: 11)),
              ],
            ),
            const SizedBox(height: 5),
            Text(review['message']?.toString() ?? ''),
            if (answer.isNotEmpty) ...[
              const Divider(),
              const Text('Risposta dell’autore', style: TextStyle(fontWeight: FontWeight.w600)),
              Text(answer),
              if (!AppConfig.isTenantApp) ReviewConversation(
                key: ValueKey('review-conversation-'+review['resource_rating_id'].toString()),
                reviewId: JsonParse.intValue(review['resource_rating_id']),
              ),
            ],
            if (review['can_author_reply'] == true)
              TextButton(onPressed: _busy ? null : () => _compose(review: review),
                  child: Text(answer.isEmpty ? 'Rispondi' : 'Modifica risposta')),
          ],
        ),
      ),
    );
  }

  Widget _reviewList() => FutureBuilder<Map<String, dynamic>>(
    future: _reviews,
    builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: TextButton(
        onPressed: () => setState(() => _reviews = _loadReviews()),
        child: Text('${_error(snapshot.error)} — Riprova'),
      ));
      if (!snapshot.hasData || snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      final data = snapshot.data!;
      final reviews = (data['reviews'] as List? ?? const []).whereType<Map>()
          .map((r) => Map<String, dynamic>.from(r)).toList();
      final p = data['pagination'];
      final last = p is Map ? JsonParse.intValue(p['last_page']) : 1;
      return ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          if (reviews.isEmpty)
            const Padding(padding: EdgeInsets.all(16), child: Text('Nessuna recensione.')),
          for (final review in reviews) _reviewTile(review),
          if (_reviewPage > 1 || _reviewPage < last)
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              TextButton(onPressed: _reviewPage <= 1 ? null : () => setState(() {
                _reviewPage--; _reviews = _loadReviews();
              }), child: const Text('Precedente')),
              Text('Pagina $_reviewPage'),
              TextButton(onPressed: _reviewPage >= last ? null : () => setState(() {
                _reviewPage++; _reviews = _loadReviews();
              }), child: const Text('Successiva')),
            ]),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _resource,
    builder: (context, snapshot) {
      if (!snapshot.hasData || snapshot.hasError) return Scaffold(
        appBar: AppBar(title: const Text('Risorsa')),
        body: Center(child: snapshot.hasError
            ? TextButton(onPressed: _reload, child: Text('${_error(snapshot.error)} — Riprova'))
            : const CircularProgressIndicator()),
      );
      final data = snapshot.data!;
      final title = data['title']?.toString() ?? 'Risorsa';
      // The stock XFRM response does not expose canViewFullDescription.
      // Be conservative for fileless resources without download permission.
      final full = data.containsKey('can_view_full')
          ? data['can_view_full'] == true
          : data['resource_type'] != 'fileless' || data['can_download'] == true;
      final threadId = JsonParse.intValue(data['discussion_thread_id'],
          fallback: widget.discussionThreadId);
      final description = full ? data['description_parsed']?.toString() : null;
      final owner = JsonParse.intValue(data['user_id']);
      return DefaultTabController(
        length: threadId > 0 && !AppConfig.isTenantApp ? 3 : 2,
        initialIndex: widget.initialReviews || widget.reviewId != null ? 1 : (widget.initialComments && threadId > 0 && !AppConfig.isTenantApp ? 2 : 0),
        child: Scaffold(
          appBar: AppBar(title: Text(title), actions: [
            IconButton(onPressed: _busy ? null : _reload, icon: const Icon(Icons.refresh)),
          ]),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(padding: const EdgeInsets.all(8), child: Wrap(
                spacing: 6, crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _stars(data['rating_avg']),
                  Text('(${JsonParse.intValue(data['review_count'])} recensioni)'),
                  Text(data['version']?.toString() ?? ''),
                ],
              )),
              TabBar(tabs: [const Tab(text: 'Risorsa'), const Tab(text: 'Recensioni'),
                if (threadId > 0 && !AppConfig.isTenantApp) const Tab(text: 'Commenti'),
              ]),
              if (_busy) const LinearProgressIndicator(),
              Expanded(child: TabBarView(children: [
                ListView(padding: const EdgeInsets.all(8), children: [
                  Text(data['username']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (description != null && description.isNotEmpty)
                    Html(data: description)
                  else Text(full ? data['description']?.toString() ?? data['tag_line']?.toString() ?? ''
                    : data['tag_line']?.toString() ?? ''),
                  Wrap(spacing: 8, children: [
                    if (!AppConfig.isTenantApp) ResourceReactionButton(
                      target: {'kind': 'resource', 'resource_id': widget.resourceId},
                      canReact: data['can_react'] == true,
                      count: JsonParse.intValue(data['reaction_count']),
                      reactionId: JsonParse.intValue(data['visitor_reaction_id']),
                    ),
                    if (threadId > 0 && AppConfig.isTenantApp)
                      OutlinedButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ThreadDetailPage(threadId: threadId, forumTitle: title),
                      )), child: const Text('Commenti')),
                    if (data['can_download'] == true && (data['current_download_url'] != null || data['download_url'] != null || widget.downloadUrl != null))
                      FilledButton(onPressed: () => _openDownload(data), child: const Text('Download')),
                  ]),
                ]),
                Column(children: [
                  if ((data['can_rate'] == true || (AppConfig.isTenantApp && (_visitorId ?? 0) > 0 && _visitorId != owner)) && widget.reviewId == null)
                    TextButton(onPressed: _busy ? null : () => _compose(),
                        child: const Text('Scrivi una recensione')),
                  Expanded(child: _reviewList()),
                ]),
                if (threadId > 0 && !AppConfig.isTenantApp)
                  ListView(padding: const EdgeInsets.all(8), children: [
                    ReviewConversation.resource(resourceId: widget.resourceId),
                  ]),
              ])),
            ],
          ),
        ),
      );
    },
  );
}
