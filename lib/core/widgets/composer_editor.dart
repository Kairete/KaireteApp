import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import '../utils/content_markup.dart';

/// Edits the original BBCode without round-tripping it through HTML.
class ComposerEditor extends StatefulWidget {
  const ComposerEditor({
    super.key, required this.controller, this.focusNode, this.decoration = const InputDecoration(),
    this.maxLines = 6, this.minLines, this.expands = false, this.autofocus = false,
    this.enabled = true, this.onChanged, this.onSubmitted,
    this.textAlignVertical, this.textCapitalization = TextCapitalization.sentences,
    this.compact = false,
  });
  final TextEditingController controller;
  final FocusNode? focusNode;
  final InputDecoration decoration;
  final int? maxLines, minLines;
  final bool expands, autofocus, enabled, compact;
  final ValueChanged<String>? onChanged, onSubmitted;
  final TextAlignVertical? textAlignVertical;
  final TextCapitalization textCapitalization;

  @override
  State<ComposerEditor> createState() => _ComposerEditorState();
}

class _ComposerEditorState extends State<ComposerEditor> {
  final _undo = UndoHistoryController();
  bool _preview = false;
  late bool _expanded = !widget.compact;
  static const _green = Color(0xff185c43);

  @override
  void dispose() {
    _undo.dispose();
    super.dispose();
  }

  void _insert(String before, [String after = '']) {
    final c = widget.controller;
    final s = c.selection;
    final a = s.isValid ? s.start.clamp(0, c.text.length).toInt() : c.text.length;
    final b = s.isValid ? s.end.clamp(a, c.text.length).toInt() : a;
    final selected = c.text.substring(a, b);
    c.value = TextEditingValue(
      text: c.text.replaceRange(a, b, '$before$selected$after'),
      selection: TextSelection(baseOffset: a + before.length, extentOffset: a + before.length + selected.length),
    );
    widget.onChanged?.call(c.text);
  }

  Widget _button(String label, IconData icon, VoidCallback callback) => IconButton(
    tooltip: label, icon: Icon(icon, size: 19), color: _green,
    visualDensity: VisualDensity.compact, padding: EdgeInsets.zero,
    constraints: const BoxConstraints(minWidth: 34, minHeight: 40),
    onPressed: widget.enabled && !_preview ? callback : null,
  );

  Widget _menu(String label, IconData icon, Map<String, String> values) => PopupMenuButton<String>(
    tooltip: label, enabled: widget.enabled && !_preview,
    icon: Icon(icon, size: 19, color: _green),
    onSelected: (tag) => _insert('[$tag]', '[/${tag.split('=').first}]'),
    itemBuilder: (_) => values.entries.map((e) => PopupMenuItem(value: e.value, child: Text(e.key))).toList(),
  );

  Future<void> _link() async {
    final ctrl = TextEditingController();
    final link = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Inserisci collegamento'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.url, decoration: const InputDecoration(hintText: 'https://...')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annulla')),
        TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Inserisci')),
      ],
    ));
    ctrl.dispose();
    if (!mounted || link == null) return;
    final url = Uri.tryParse(link);
    if (url == null || !['https', 'http'].contains(url.scheme) || url.host.isEmpty || link.contains(']') || link.contains('[')) return;
    final sel = widget.controller.selection;
    if (sel.isValid && !sel.isCollapsed) {
      _insert('[URL=$link]', '[/URL]');
    } else {
      _insert('[URL=$link]$link[/URL]');
    }
  }

  void _list(bool numbered) {
    final c = widget.controller;
    final s = c.selection;
    final a = s.isValid ? s.start.clamp(0, c.text.length).toInt() : c.text.length;
    final b = s.isValid ? s.end.clamp(a, c.text.length).toInt() : a;
    final selected = c.text.substring(a, b);
    final replacement = '[LIST${numbered ? '=1' : ''}]\n${selected.split('\n').map((line) => '[*]$line').join('\n')}\n[/LIST]';
    c.value = TextEditingValue(text: c.text.replaceRange(a, b, replacement),
      selection: TextSelection.collapsed(offset: a + replacement.length - 8));
    widget.onChanged?.call(c.text);
  }

  @override
  Widget build(BuildContext context) {
    final toolbar = Material(
      color: const Color(0xfff1f5f2),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
      child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (widget.compact) IconButton(
          tooltip: 'Formattazione', color: _green, icon: const Icon(Icons.text_format),
          onPressed: () => setState(() { _expanded = !_expanded; if (!_expanded) _preview = false; }),
        ),
        if (_expanded) ...[
          _button('Annulla', Icons.undo, _undo.undo),
          _button('Ripeti', Icons.redo, _undo.redo),
          _button('Grassetto', Icons.format_bold, () => _insert('[B]', '[/B]')),
          _button('Corsivo', Icons.format_italic, () => _insert('[I]', '[/I]')),
          _button('Sottolineato', Icons.format_underlined, () => _insert('[U]', '[/U]')),
          _button('Barrato', Icons.strikethrough_s, () => _insert('[S]', '[/S]')),
          _menu('Dimensione', Icons.format_size, {'Piccolo':'SIZE=3','Normale':'SIZE=4','Grande':'SIZE=6','Titolo':'HEADING=2'}),
          _menu('Colore', Icons.format_color_text, {'Verde':'COLOR=#185c43','Rosso':'COLOR=#b42318','Blu':'COLOR=#175cd3','Nero':'COLOR=#222222'}),
          _button('Sinistra', Icons.format_align_left, () => _insert('[LEFT]', '[/LEFT]')),
          _button('Centro', Icons.format_align_center, () => _insert('[CENTER]', '[/CENTER]')),
          _button('Destra', Icons.format_align_right, () => _insert('[RIGHT]', '[/RIGHT]')),
          _button('Rientro', Icons.format_indent_increase, () => _insert('[INDENT]', '[/INDENT]')),
          _button('Elenco', Icons.format_list_bulleted, () => _list(false)),
          _button('Elenco numerato', Icons.format_list_numbered, () => _list(true)),
          _button('Citazione', Icons.format_quote, () => _insert('[QUOTE]', '[/QUOTE]')),
          _button('Codice', Icons.code, () => _insert('[CODE]', '[/CODE]')),
          _button('Collegamento', Icons.link, _link),
          _button('Emoji', Icons.emoji_emotions_outlined, () => _insert('🙂')),
          IconButton(tooltip: _preview ? 'Modifica BBCode' : 'Anteprima', color: _green,
            icon: Icon(_preview ? Icons.edit_outlined : Icons.visibility_outlined),
            onPressed: () => setState(() => _preview = !_preview)),
        ],
      ]),
    );
    final Widget field = _preview
        ? SingleChildScrollView(child: Html(data: ContentMarkup.fromBbCode(widget.controller.text)))
        : TextField(
            controller: widget.controller, focusNode: widget.focusNode, undoController: _undo,
            decoration: widget.decoration, maxLines: widget.maxLines, minLines: widget.minLines,
            expands: widget.expands, autofocus: widget.autofocus, enabled: widget.enabled,
            onChanged: widget.onChanged, onSubmitted: widget.onSubmitted,
            textInputAction: widget.onSubmitted == null ? null : TextInputAction.send,
            textAlignVertical: widget.textAlignVertical, textCapitalization: widget.textCapitalization,
          );
    return Column(mainAxisSize: widget.expands ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        toolbar, if (widget.expands) Expanded(child: field) else field,
      ]);
  }
}
