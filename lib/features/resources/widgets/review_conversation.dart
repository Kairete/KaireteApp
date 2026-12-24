import 'package:flutter/material.dart';
import 'package:kairete/core/api/app_api.dart';
import 'package:kairete/core/api/xenforo_api.dart';
import 'package:kairete/core/utils/json_parse.dart';
import 'package:kairete/features/resources/services/resource_mobile_service.dart';
import 'package:kairete/features/resources/widgets/resource_reaction_button.dart';

class ReviewConversation extends StatefulWidget {
  const ReviewConversation({super.key, required int reviewId})
      : reviewId = reviewId, resourceId = null;
  const ReviewConversation.resource({super.key, required int resourceId})
      : resourceId = resourceId, reviewId = null;
  final int? reviewId;
  final int? resourceId;
  @override
  State<ReviewConversation> createState() => _ReviewConversationState();
}

class _ReviewConversationState extends State<ReviewConversation> {
  final _service = ResourceMobileService();
  Map<String, dynamic>? _meta;
  final _rows = <Map<String, dynamic>>[];
  bool _loading = true, _busy = false, _error = false;
  int _cursor = 0;
  bool _more = false;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load({bool append = false}) async {
    if (mounted) setState(() { _loading = true; _error = false; });
    try {
      final result = await _service.get(widget.resourceId == null ? 'review-conversation' : 'resource-comments', {
        ..._target, 'after': append ? _cursor : 0,
      });
      if (!mounted) return;
      final raw = result['conversation'];
      setState(() {
        _meta = raw is Map ? Map<String, dynamic>.from(raw) : null;
        if (!append) _rows.clear();
        final seen = _rows.map((r) => r['comment_id']).toSet();
        final rows = (_meta?['comments'] as List? ?? const []).whereType<Map>();
        for (final row in rows) {
          if (seen.add(row['comment_id'])) _rows.add(Map<String, dynamic>.from(row));
        }
        _cursor = JsonParse.intValue(_meta?['next_cursor']);
        _more = _meta?['has_more'] == true;
      });
    } catch (_) { if (mounted) setState(() => _error = true); }
    finally { if (mounted) setState(() => _loading = false); }
  }
  Map<String, dynamic> get _target => widget.resourceId == null
      ? {'review_id': widget.reviewId} : {'resource_id': widget.resourceId};
  Future<void> _reply(int parent) async {
    final text = TextEditingController();
    final result = await showDialog<String>(context: context,
      builder: (context) => AlertDialog(title: const Text('Rispondi'),
        content: TextField(controller: text, autofocus: true, minLines: 2, maxLines: 6),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annulla')),
          TextButton(onPressed: () => Navigator.pop(context, text.text.trim()), child: const Text('Invia')),
        ]));
    text.dispose();
    if (result == null || result.isEmpty || !mounted) return;
    await _write(widget.resourceId == null ? 'review-comment' : 'resource-comment', {'message': result, 'parent_comment_id': parent});
  }
  Future<void> _delete(int id) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) =>
      AlertDialog(title: const Text('Eliminare il commento?'), actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annulla')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Elimina')),
      ]));
    if (confirmed == true && mounted) await _write('review-comment-delete', {'comment_id': id});
  }
  Future<void> _write(String action, Map<String, dynamic> body) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (widget.resourceId != null && action == 'review-comment-delete') {
        await AppApi.instance.applySession();
        final result = await AppApi.instance.xenforo.delete('api/posts/${body['comment_id']}');
        final error = XenforoApi.firstErrorMessage(result);
        if (error != null || result['success'] != true) throw StateError(error ?? 'Operazione non confermata.');
      } else {
        await _service.post(action, {..._target, ...body});
      }
      if (mounted) await _load();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Operazione non riuscita.')));
    } finally { if (mounted) setState(() => _busy = false); }
  }
  Widget _reaction(Map<String, dynamic> data, {int? commentId}) =>
      ResourceReactionButton(
        key: ValueKey(commentId ?? 'reply'),
        target: {'kind': widget.resourceId != null ? 'resource_comment' : (commentId == null ? 'review_reply' : 'review_comment'),
          ..._target, if (commentId != null) 'comment_id': commentId},
        canReact: data['can_react'] == true,
        count: JsonParse.intValue(data['reaction_count']),
        reactionId: JsonParse.intValue(data['visitor_reaction_id']),
      );
  @override
  Widget build(BuildContext context) {
    if (_loading && _meta == null) return const LinearProgressIndicator();
    if (_error) return TextButton(onPressed: () => _load(), child: const Text('Riprova conversazione'));
    final meta = _meta;
    if (meta == null) return const SizedBox.shrink();
    final byId = {for (final row in _rows) JsonParse.intValue(row['comment_id']): row};
    int depth(Map<String,dynamic> row) {
      var parent = JsonParse.intValue(row['parent_comment_id']);
      var level = 0;
      final seen = <int>{};
      while (parent > 0 && byId.containsKey(parent) && seen.add(parent) && level < 2) {
        level++; parent = JsonParse.intValue(byId[parent]!['parent_comment_id']);
      }
      return level;
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (widget.resourceId == null) _reaction(meta),
        if (meta['can_discuss'] == true)
          TextButton(onPressed: _busy ? null : () => _reply(0), child: const Text('Rispondi')),
      ]),
      for (final row in _rows)
        Padding(padding: EdgeInsets.only(left: 14.0 * depth(row), top: 4, bottom: 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(row['username']?.toString() ?? 'Utente', style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(row['message_plain_text']?.toString() ?? ''),
            Wrap(children: [
              _reaction(row, commentId: JsonParse.intValue(row['comment_id'])),
              if (meta['can_discuss'] == true) TextButton(
                onPressed: _busy ? null : () => _reply(JsonParse.intValue(row['comment_id'])),
                child: const Text('Rispondi')),
              if (row['can_delete'] == true) TextButton(
                onPressed: _busy ? null : () => _delete(JsonParse.intValue(row['comment_id'])),
                child: const Text('Elimina')),
            ]),
          ])),
      if (_more) TextButton(onPressed: _loading ? null : () => _load(append: true), child: const Text('Altri commenti')),
    ]);
  }
}
