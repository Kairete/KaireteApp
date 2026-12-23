import 'package:flutter/material.dart';
import 'package:kairete/core/services/reaction_catalog.dart';
import 'package:kairete/core/widgets/reaction_face.dart';
import 'package:kairete/core/utils/json_parse.dart';
import 'package:kairete/features/resources/services/resource_mobile_service.dart';

class ResourceReactionButton extends StatefulWidget {
  const ResourceReactionButton({super.key, required this.target,
    required this.canReact, required this.count, required this.reactionId});
  final Map<String, dynamic> target;
  final bool canReact;
  final int count;
  final int reactionId;
  @override
  State<ResourceReactionButton> createState() => _ResourceReactionButtonState();
}

class _ResourceReactionButtonState extends State<ResourceReactionButton> {
  int? _count, _reaction;
  bool _busy = false;
  @override
  void didUpdateWidget(covariant ResourceReactionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count || oldWidget.reactionId != widget.reactionId) {
      _count = null; _reaction = null;
    }
  }
  Future<void> _select() async {
    if (_busy || !widget.canReact) return;
    setState(() => _busy = true);
    try {
      final catalog = ReactionCatalog.instance;
      await catalog.ensureLoaded();
      if (!mounted) return;
      final id = await showModalBottomSheet<int>(
        context: context,
        builder: (context) => SafeArea(
          child: Padding(padding: const EdgeInsets.all(14), child: Wrap(
            spacing: 10, runSpacing: 8,
            children: [
              for (final icon in catalog.icons)
                Tooltip(message: icon.title,
                  child: IconButton(onPressed: () => Navigator.pop(context, icon.reactionId),
                    icon: ReactionFace(icon: icon))),
              if (catalog.icons.isEmpty)
                TextButton(onPressed: () => Navigator.pop(context, 1),
                  child: const Text('Like')),
            ],
          )),
        ),
      );
      if (!mounted || id == null) return;
      final result = await ResourceMobileService().post('resource-react', {
        ...widget.target, 'reaction_id': id,
      });
      if (mounted) setState(() {
        _count = JsonParse.intValue(result['reaction_count']);
        _reaction = JsonParse.intValue(result['visitor_reaction_id']);
      });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossibile aggiornare la reazione.')));
    } finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    final active = _reaction ?? widget.reactionId;
    final count = _count ?? widget.count;
    final face = ReactionCatalog.instance.iconFor(active);
    return TextButton.icon(
      onPressed: widget.canReact && !_busy ? _select : null,
      icon: active > 0 && face != null ? ReactionFace(icon: face, size: 19)
        : Icon(active > 0 ? Icons.thumb_up : Icons.thumb_up_outlined,
            size: 16, color: active > 0 ? Colors.green : null),
      label: Text(count > 0 ? 'Like ($count)' : 'Like'),
    );
  }
}
