import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:kairete/core/api/xenforo_api.dart';
import 'package:kairete/core/theme/app_theme.dart';
import 'package:kairete/core/utils/json_parse.dart';
import 'package:kairete/features/forum/pages/thread_detail_page.dart';
import 'package:kairete/features/omnifeed/utils/omnifeed_navigation.dart';
import 'package:kairete/features/resources/services/resources_api.dart';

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
                  Card(margin: const EdgeInsets.fromLTRB(8, 3, 8, 3),
                    color: Colors.white, child: ListTile(
                      leading: CircleAvatar(backgroundColor: AppTheme.brandPrimary.withOpacity(.10),
                        child: Icon(Icons.folder_outlined, color: AppTheme.brandPrimary)),
                      title: Text(_str(r['title']), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (_str(r['tag_line']).isNotEmpty) Text(_str(r['tag_line']), maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                        Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center,
                          children: [if (_author(r).isNotEmpty) Text(_author(r)),
                            if (_version(r).isNotEmpty) Text(_version(r)),
                            _stars(r['rating_avg']),
                            Text('${JsonParse.intValue(r['download_count'])} download')]),
                      ]),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: JsonParse.intValue(r['resource_id']) <= 0 ? null : () =>
                        Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => ResourceDetailPage(resourceId: JsonParse.intValue(r['resource_id'])))),
                    )),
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
  const ResourceDetailPage({super.key, required this.resourceId});
  final int resourceId;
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
      final thread = JsonParse.intValue(r['discussion_thread_id']);
      final visible = !r.containsKey('can_view_full') || JsonParse.boolValue(r['can_view_full']);
      final html = visible ? _str(r['description_parsed']) : '';
      final description = visible ? _str(r['description']) : '';
      return DefaultTabController(length: 2, child: Scaffold(
        appBar: AppBar(title: Text(_str(r['title']), maxLines: 1, overflow: TextOverflow.ellipsis),
          bottom: const TabBar(tabs: [Tab(text: 'Risorsa'), Tab(text: 'Recensioni')]),
          actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh), tooltip: 'Aggiorna')]),
        body: TabBarView(children: [
          ListView(padding: const EdgeInsets.all(16), children: [
            Text(_str(r['title']), style: Theme.of(context).textTheme.headlineSmall),
            if (_str(r['tag_line']).isNotEmpty) Text(_str(r['tag_line'])),
            const SizedBox(height: 8),
            Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              _stars(r['rating_avg']),
              Text('${JsonParse.intValue(r['download_count'])} download'),
              if (_version(r).isNotEmpty) Text('Versione ${_version(r)}'),
            ]),
            if (_author(r).isNotEmpty)
              Align(alignment: Alignment.centerLeft, child: TextButton(
                onPressed: authorId > 0 ? () => OmnifeedNavigation.openUserProfile(authorId) : null,
                child: Text(_author(r)))),
            const Divider(),
            if (html.isNotEmpty) Html(data: html)
            else if (description.isNotEmpty) Text(description),
            if (thread > 0)
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ThreadDetailPage(threadId: thread))),
                icon: const Icon(Icons.forum_outlined), label: const Text('Discussione')),
          ]),
          _Reviews(resourceId: widget.resourceId),
        ]),
      ));
    });
}

class _Reviews extends StatefulWidget {
  const _Reviews({required this.resourceId});
  final int resourceId;
  @override
  State<_Reviews> createState() => _ReviewsState();
}
class _ReviewsState extends State<_Reviews> {
  final _api = ResourcesApi();
  int _page = 1;
  late Future<ResourcePageData> _reviews;
  @override
  void initState() { super.initState(); _reviews = _load(); }
  Future<ResourcePageData> _load() => _api.reviews(widget.resourceId, _page);
  @override
  Widget build(BuildContext context) => FutureBuilder<ResourcePageData>(
    future: _reviews,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (snap.hasError) return _errorView(snap.error, () => setState(() => _reviews = _load()));
      final data = snap.data!;
      return ListView(padding: const EdgeInsets.all(8), children: [
        if (data.items.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Nessuna recensione.')),
        for (final r in data.items)
          Card(child: Padding(padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_author(r), style: const TextStyle(fontWeight: FontWeight.bold)),
              _stars(r['rating']),
              const SizedBox(height: 4),
              Text(_str(r['message'])),
              if (_str(r['author_response']).isNotEmpty) ...[
                const Divider(), const Text('Risposta dell’autore', style: TextStyle(fontWeight: FontWeight.w600)),
                Text(_str(r['author_response'])),
              ],
            ]))),
        _Paging(page: _page, last: data.lastPage, onPage: (p) {
          setState(() { _page = p; _reviews = _load(); });
        }),
      ]);
    });
}
