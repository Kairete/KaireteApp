import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:kairete/core/api/xenforo_api.dart';
import 'package:kairete/core/theme/app_theme.dart';
import 'package:kairete/core/utils/json_parse.dart';
import 'package:kairete/features/forum/pages/thread_detail_page.dart';
import 'package:kairete/features/omnifeed/utils/omnifeed_navigation.dart';
import 'package:kairete/features/resources/services/resources_api.dart';
import 'package:kairete/features/feed/widgets/feed_card_widgets.dart';
import 'package:kairete/features/feed/widgets/feed_comment_bar.dart';
import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';
import 'package:kairete/features/omnifeed/utils/omnifeed_time.dart';
import 'package:kairete/features/omnifeed/widgets/omnifeed_resource_card.dart';

String _error(Object? error) => error is DioException
    ? XenforoApi.connectionMessage(error)
    : error is StateError ? error.message : 'Impossibile caricare le risorse.';

String _str(dynamic value) => value?.toString() ?? '';
String _author(ResourceJson r) {
  if (JsonParse.boolValue(r['is_anonymous'])) return 'Utente anonimo';
  final user = r['User'];
  return _str((user is Map ? user['username'] : null) ?? r['username']);
}
String _version(ResourceJson r) {
  final v = r['CurrentVersion'];
  return _str((v is Map ? v['version_string'] : null) ??
      r['version_string'] ?? r['version']);
}
Widget _stars(dynamic raw) {
  final val = double.tryParse(_str(raw)) ?? 0;
  return Row(mainAxisSize: MainAxisSize.min, children: [
    for (var i = 1; i <= 5; i++)
      Icon(val >= i ? Icons.star : val >= i - .5 ? Icons.star_half : Icons.star_border,
          color: Colors.amber.shade800, size: 15),
  ]);
}
Widget _errorView(Object? error, VoidCallback retry) => Center(
    child: Padding(padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_error(error), textAlign: TextAlign.center),
        TextButton(onPressed: retry, child: const Text('Riprova')),
      ])));

OmnifeedItem _resourceFeedItem(ResourceJson r) {
  final id = JsonParse.intValue(r['resource_id']);
  return OmnifeedItem.fromFeedJson({
    ...r,
    'item_id': OmnifeedItemId.encode(OmnifeedItemId.typeResource, id),
    'content_id': id, 'content_type': 'resource',
    'ContentTitle': r['title'], 'message_plain_text': r['tag_line'],
    'item_date': r['resource_date'],
    'version_string': _version(r),
    'preview_has_more': true,
    // Catalog payloads do not guarantee that the associated thread is visible.
    'discussion_thread_id': 0,
    'review_count': r['real_review_count'] ?? r['review_count'],
  });
}

class ResourcesPage extends StatefulWidget {
  const ResourcesPage({super.key});
  @override
  State<ResourcesPage> createState() => _ResourcesPageState();
}

class _ResourcesPageState extends State<ResourcesPage> {
  final _api = ResourcesApi();
  int _category = 0, _page = 1;
  String _order = 'last_update';
  late Future<List<ResourceJson>> _categories;
  late Future<ResourcePageData> _items;

  @override
  void initState() {
    super.initState();
    _categories = _api.categories();
    _items = _load();
  }

  Future<ResourcePageData> _load() =>
      _api.list(category: _category, pageNumber: _page, order: _order);
  void _reload() => setState(() => _items = _load());
  Future<void> _refresh() async {
    _reload();
    try { await _items; } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.feedFooterBg,
    appBar: AppBar(title: const Text('Risorse'), actions: [
      IconButton(tooltip: 'Aggiorna', onPressed: () {
        setState(() {
          _categories = _api.categories();
          _items = _load();
        });
      }, icon: const Icon(Icons.refresh))
    ]),
    body: Column(children: [
      Container(color: Colors.white, padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: FutureBuilder<List<ResourceJson>>(
          future: _categories,
          builder: (context, snap) {
            final categories = <int,String>{0: 'Tutte le categorie'};
            for (final c in snap.data ?? <ResourceJson>[]) {
              final id = JsonParse.intValue(c['resource_category_id']);
              if (id > 0) categories[id] = _str(c['title']);
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              DropdownButton<int>(
                isExpanded: true,
                value: categories.containsKey(_category) ? _category : 0,
                items: categories.entries.map((c) => DropdownMenuItem(
                  value: c.key, child: Text(c.value, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (id) {
                  if (id == null) return;
                  setState(() { _category = id; _page = 1; _items = _load(); });
                }),
              if (snap.hasError)
                TextButton(onPressed: () => setState(() => _categories = _api.categories()),
                    child: const Text('Categorie non disponibili · Riprova')),
              DropdownButton<String>(
                isExpanded: true, value: _order,
                items: const [
                  DropdownMenuItem(value: 'last_update', child: Text('Ultimi aggiornamenti')),
                  DropdownMenuItem(value: 'resource_date', child: Text('Più recenti')),
                  DropdownMenuItem(value: 'download_count', child: Text('Più scaricate')),
                  DropdownMenuItem(value: 'rating_weighted', child: Text('Più apprezzate')),
                ],
                onChanged: (order) {
                  if (order == null) return;
                  setState(() { _order = order; _page = 1; _items = _load(); });
                }),
            ]);
          })),
      Expanded(child: FutureBuilder<ResourcePageData>(
        future: _items,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return _errorView(snap.error, _reload);
          final data = snap.data!;
          return RefreshIndicator(onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 6),
              children: [
                if (data.items.isEmpty)
                  const Padding(padding: EdgeInsets.all(24), child: Text('Nessuna risorsa disponibile.')),
                for (final r in data.items)
                  if (JsonParse.intValue(r['resource_id']) > 0)
                    Builder(builder: (_) {
                      final item = _resourceFeedItem(r);
                      return OmnifeedResourceCard(item: item,
                        onAuthorTap: item.author?.userId == null ? null :
                          () => OmnifeedNavigation.openAuthor(item));
                    }),
                _Paging(page: _page, last: data.lastPage, onPage: (p) {
                  setState(() { _page = p; _items = _load(); });
                }),
              ],
            ));
        }))
    ]),
  );
}

class _Paging extends StatelessWidget {
  const _Paging({required this.page, required this.last, required this.onPage});
  final int page, last;
  final ValueChanged<int> onPage;
  @override
  Widget build(BuildContext context) => last <= 1 && page <= 1 ? const SizedBox.shrink() :
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      IconButton(tooltip: 'Pagina precedente', onPressed: page > 1 ? () => onPage(page - 1) : null,
        icon: const Icon(Icons.chevron_left)),
      Text('Pagina $page di $last'),
      IconButton(tooltip: 'Pagina successiva', onPressed: page < last ? () => onPage(page + 1) : null,
        icon: const Icon(Icons.chevron_right)),
    ]);
}

class ResourceDetailPage extends StatefulWidget {
  const ResourceDetailPage({super.key, required this.resourceId,
    this.initialReviews = false, this.initialComments = false,
    this.discussionThreadId = 0, this.reviewId});
  final int resourceId;
  final bool initialReviews, initialComments;
  final int discussionThreadId;
  final int? reviewId;
  int get initialTabIndex => initialReviews || reviewId != null ? 2 : initialComments ? 1 : 0;
  @override
  State<ResourceDetailPage> createState() => _ResourceDetailPageState();
}

class _ResourceDetailPageState extends State<ResourceDetailPage> {
  final _api = ResourcesApi();
  late Future<ResourceJson> _detail;
  @override
  void initState() { super.initState(); _detail = _api.detail(widget.resourceId); }
  void _reload() => setState(() => _detail = _api.detail(widget.resourceId));

  @override
  Widget build(BuildContext context) => FutureBuilder<ResourceJson>(
    future: _detail,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done || snap.hasError) {
        return Scaffold(appBar: AppBar(title: const Text('Risorsa')),
          body: snap.hasError ? _errorView(snap.error, _reload) :
            const Center(child: CircularProgressIndicator()));
      }
      final r = snap.data!;
      final user = r['User'];
      final authorId = JsonParse.intValue(r['user_id'] ?? (user is Map ? user['user_id'] : null));
      final thread = JsonParse.intValue(r['discussion_thread_id'],
          fallback: widget.discussionThreadId);
      final visible = !r.containsKey('can_view_full') || JsonParse.boolValue(r['can_view_full']);
      final html = visible ? _str(r['description_parsed']) : '';
      final description = visible ? _str(r['description']) : '';
      final feedItem = _resourceFeedItem(r);
      final meta = feedItem.resourceData!;
      final date = formatOmnifeedCardDate(feedItem.itemDate);
      return DefaultTabController(length: 4, initialIndex: widget.initialTabIndex,
        child: Scaffold(
          backgroundColor: AppTheme.feedFooterBg,
          appBar: AppBar(title: const Text('Risorse'),
            actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh), tooltip: 'Aggiorna')]),
          body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FeedCardAuthorHeader(
              avatarUrl: feedItem.author?.avatarUrl,
              authorName: _author(r),
              moduleLabel: feedItem.categoryLabel,
              dateLabel: date,
              metaTrailing: Wrap(spacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('◉ ${meta.viewCount}', style: const TextStyle(fontSize: 11)),
                Text('↓ ${meta.downloadCount}', style: const TextStyle(fontSize: 11)),
                _stars(r['rating_avg']),
                Text('${meta.reviewCount} recensioni', style: const TextStyle(fontSize: 11)),
              ]),
              onAuthorTap: authorId > 0 ? () => OmnifeedNavigation.openUserProfile(authorId) : null,
              trailing: const SizedBox.shrink()),
            feedCardDivider,
            Container(color: Colors.white, padding: const EdgeInsets.all(9),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  FeedCardAvatar(url: OmnifeedResourceCard.safeUrl(meta.iconUrl)?.toString(),
                    name: _str(r['title']), size: 32),
                  const SizedBox(width: 6),
                  Expanded(child: Wrap(spacing: 5, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text(_str(r['title']), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                    if (meta.version.isNotEmpty) Text(meta.version,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  ])),
                ]),
                if (feedItem.tags.isNotEmpty)
                  FeedCardTagsContinueRow(tags: feedItem.tags, embeddedInBody: true),
              ])),
            ColoredBox(color: AppTheme.brandPrimary, child: TabBar(
              isScrollable: true, tabAlignment: TabAlignment.start,
              labelColor: AppTheme.brandPrimary, unselectedLabelColor: Colors.white,
              indicator: const BoxDecoration(color: Colors.white),
              indicatorSize: TabBarIndicatorSize.tab,
              labelPadding: const EdgeInsets.symmetric(horizontal: 10),
              tabs: [
                const Tab(text: 'Panoramica'),
                const Tab(text: 'Commenti'),
                Tab(text: 'Recensioni (${meta.reviewCount})'),
                const Tab(text: 'Cronologia'),
              ])),
            Expanded(child: TabBarView(children: [
              ColoredBox(color: Colors.white, child: ListView(padding: const EdgeInsets.all(12), children: [
                if (_str(r['tag_line']).isNotEmpty) Text(_str(r['tag_line'])),
                if (html.isNotEmpty) Html(data: html)
                else if (description.isNotEmpty) Text(description),
                const SizedBox(height: 8),
                Builder(builder: (context) => Wrap(spacing: 6, runSpacing: 4, children: [
                  OutlinedButton.icon(icon: const Icon(Icons.forum_outlined, size: 16),
                    onPressed: thread > 0 ? () => DefaultTabController.of(context).animateTo(1) : null,
                    label: const Text('Commenti')),
                  FilledButton.icon(icon: const Icon(Icons.star_outline, size: 16),
                    onPressed: () => DefaultTabController.of(context).animateTo(2),
                    label: Text('Recensioni (${meta.reviewCount})'),
                    style: FilledButton.styleFrom(backgroundColor: AppTheme.brandPrimary)),
                ])),
              ])),
              thread > 0
                  ? ThreadDetailPage(key: ValueKey(thread), threadId: thread,
                      embeddedComments: true)
                  : const Center(child: Text('Commenti non disponibili.')),
              _Reviews(resourceId: widget.resourceId, reviewId: widget.reviewId,
                canReview: JsonParse.boolValue(r['can_rate'])),
              _ResourceHistory(resourceId: widget.resourceId),
            ])),
          ]),
        ));
    });
}

class _Reviews extends StatefulWidget {
  const _Reviews({required this.resourceId, this.reviewId, required this.canReview});
  final bool canReview;
  final int resourceId;
  final int? reviewId;
  @override
  State<_Reviews> createState() => _ReviewsState();
}
class _ReviewsState extends State<_Reviews> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  bool _sending = false;
  int _rating = 5;
  final _message = TextEditingController();
  final _focus = FocusNode();
  @override
  void dispose() {
    _message.dispose();
    _focus.dispose();
    super.dispose();
  }
  Future<void> _compose() async {
    final message = _message.text.trim();
    if (_sending || message.isEmpty) return;
    setState(() => _sending = true);
    try {
      await _api.createReview(widget.resourceId, _rating, message);
      if (mounted) {
        _message.clear();
        _focus.unfocus();
        setState(() { _page = 1; _reviews = _load(); });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_error(e))));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
  final _api = ResourcesApi();
  int _page = 1;
  late Future<ResourcePageData> _reviews;
  @override
  void initState() { super.initState(); _reviews = _load(); }
  Future<ResourcePageData> _load() async {
    final page = await _api.reviews(widget.resourceId, _page);
    final selected = widget.reviewId;
    if (_page != 1 || selected == null || selected <= 0) return page;
    final rows = page.items.toList();
    final index = rows.indexWhere((r) => JsonParse.intValue(r['resource_rating_id']) == selected);
    if (index >= 0) {
      rows.insert(0, rows.removeAt(index));
    } else {
      try { rows.insert(0, await _api.review(widget.resourceId, selected)); }
      catch (_) { throw StateError('La recensione selezionata non è disponibile.'); }
    }
    return ResourcePageData(rows, page.lastPage);
  }
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      Expanded(child: FutureBuilder<ResourcePageData>(
    future: _reviews,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (snap.hasError) return _errorView(snap.error, () => setState(() => _reviews = _load()));
      final data = snap.data!;
      return ListView(padding: const EdgeInsets.all(8), children: [
        if (data.items.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Nessuna recensione.')),
        for (final r in data.items)
          _ReviewRow(review: r),
        _Paging(page: _page, last: data.lastPage, onPage: (p) {
          setState(() { _page = p; _reviews = _load(); });
        }),
      ]);
    })),
      if (widget.canReview) ...[
        ColoredBox(color: Colors.white, child: Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(tooltip: '$i stelle', onPressed: _sending ? null : () => setState(() => _rating = i),
                icon: Icon(i <= _rating ? Icons.star : Icons.star_border, color: Colors.amber.shade800),
                visualDensity: VisualDensity.compact),
          ],
        )),
        FeedCommentBar(controller: _message, focusNode: _focus, isSending: _sending,
          onSend: _compose, hintText: 'Scrivi una recensione…'),
      ],
    ]);
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.review});
  final ResourceJson review;
  @override
  Widget build(BuildContext context) {
    final isAnon = JsonParse.boolValue(review['is_anonymous']);
    final user = review['User'];
    final id = isAnon ? 0 : JsonParse.intValue(review['user_id'] ??
        (user is Map ? user['user_id'] : null));
    final avatar = !isAnon && user is Map ? user['avatar_urls'] : null;
    final url = avatar is Map ? (avatar['s'] ?? avatar['m'])?.toString() : null;
    final response = _str(review['author_response']);
    final date = formatOmnifeedCardDate(JsonParse.intOrNull(review['rating_date']));
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 5),
      decoration: const BoxDecoration(color: Colors.white,
        border: Border(bottom: BorderSide(color: AppTheme.cardBorder))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FeedCardAvatar(url: url, name: _author(review), size: 32,
          onTap: id > 0 ? () => OmnifeedNavigation.openUserProfile(id) : null),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 4, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
            InkWell(onTap: id > 0 ? () => OmnifeedNavigation.openUserProfile(id) : null,
              child: Text(_author(review), style: TextStyle(fontSize: 13,
                fontWeight: FontWeight.w600, color: AppTheme.brandPrimary))),
            _stars(review['rating']),
            if (date.isNotEmpty) Text(date, style: const TextStyle(fontSize: 11,
              color: AppTheme.textSecondary)),
            if (_version(review).isNotEmpty) Text('Versione: ${_version(review)}',
              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ]),
          const SizedBox(height: 3),
          Text(_str(review['message']), style: const TextStyle(fontSize: 14, color: Colors.black)),
          if (review.containsKey('vote_score'))
            Text('Utilità: ${JsonParse.intValue(review['vote_score'])}',
              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          if (response.isNotEmpty)
            Container(margin: const EdgeInsets.only(top: 5),
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: AppTheme.feedItemChromeBg,
                border: Border(left: BorderSide(color: AppTheme.brandPrimary, width: 2))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const FeedCardAvatar(name: 'Autore', size: 25),
                const SizedBox(width: 6),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Risposta dell’autore', style: TextStyle(fontSize: 12,
                    fontWeight: FontWeight.w600, color: AppTheme.brandPrimary)),
                  Text(response, style: const TextStyle(fontSize: 13)),
                ])),
              ])),
        ])),
      ]),
    );
  }
}

class _ResourceHistory extends StatefulWidget {
  const _ResourceHistory({required this.resourceId});
  final int resourceId;
  @override
  State<_ResourceHistory> createState() => _ResourceHistoryState();
}
class _ResourceHistoryState extends State<_ResourceHistory> {
  final _api = ResourcesApi();
  int _page = 1;
  late Future<ResourcePageData> _updates;
  @override
  void initState() { super.initState(); _updates = _api.updates(widget.resourceId, _page); }
  @override
  Widget build(BuildContext context) => FutureBuilder<ResourcePageData>(
    future: _updates,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (snap.hasError) return _errorView(snap.error,
        () => setState(() => _updates = _api.updates(widget.resourceId, _page)));
      final data = snap.data!;
      return ListView(padding: const EdgeInsets.all(8), children: [
        if (data.items.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Nessun aggiornamento.')),
        for (final update in data.items)
          Card(child: ListTile(
            title: Text(_str(update['title'])),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(formatOmnifeedCardDate(JsonParse.intOrNull(update['post_date']))),
              if (_str(update['message_parsed']).isNotEmpty) Html(data: _str(update['message_parsed']))
              else Text(_str(update['message'])),
            ]),
          )),
        _Paging(page: _page, last: data.lastPage, onPage: (p) {
          setState(() { _page = p; _updates = _api.updates(widget.resourceId, _page); });
        }),
      ]);
    });
}

