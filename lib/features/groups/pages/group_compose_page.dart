import 'package:kairete/core/widgets/composer_editor.dart';
import 'package:kairete/core/widgets/inline_audio_player.dart';
import 'package:kairete/core/models/feed_attachment.dart';
import 'package:kairete/core/services/attachment_service.dart';
import 'package:kairete/core/utils/attachment_picker.dart' as attach_pick;
import 'package:flutter/material.dart';
import 'package:kairete/core/utils/app_toast.dart';
import 'package:kairete/features/groups/services/groups_service.dart';

class GroupComposePage extends StatefulWidget {
  const GroupComposePage({super.key, required this.groupId});

  final int groupId;

  @override
  State<GroupComposePage> createState() => _GroupComposePageState();
}

class _GroupComposePageState extends State<GroupComposePage> {
  final _ctrl = TextEditingController();
  final _service = GroupsService();
  bool _sending = false;
  final _files = <({String path, String filename})>[];

  Future<void> _pick(attach_pick.AttachmentKind kind) async {
    final files = await attach_pick.pickPostAttachments(kind);
    if (!mounted || _sending) return;
    setState(() {
      for (final file in files) {
        if (!_files.any((f) => f.path == file.path)) {
          _files.add((path: file.path, filename: file.displayName));
        }
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    final text = _ctrl.text.trim();
    if ((text.isEmpty && _files.isEmpty) || _sending) return;

    setState(() => _sending = true);
    try {
      final session = _files.isEmpty ? null : await AttachmentService().uploadGroupFiles(groupId: widget.groupId, files: _files);
      if (session != null && session.key.isEmpty) throw AttachmentException('Sessione allegati non valida.');
      await _service.createPost(groupId: widget.groupId, message: text, attachmentKey: session?.key ?? '', attachmentCount: _files.length);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AttachmentException catch (e) {
      AppToast.error(e.message);
    } on GroupsException catch (e) {
      AppToast.error(e.message);
    } catch (_) {
      AppToast.error('Impossibile pubblicare il post.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _ctrl.text.trim().isNotEmpty || _files.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuovo post'),
        actions: [
          TextButton(
            onPressed: canSend && !_sending ? _publish : null,
            child: Text(_sending ? '...' : 'Pubblica'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Expanded(child: ComposerEditor(
          controller: _ctrl,
          autofocus: true,
          maxLines: null,
          expands: true,
          enabled: !_sending,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Scrivi qualcosa…',
            alignLabelWithHint: true,
            border: InputBorder.none,
          ),
        )),
        Flexible(child: ListView(shrinkWrap: true, children: [for (final file in _files) ...[
          Chip(label: Text(file.filename), onDeleted: _sending ? null : () => setState(() => _files.remove(file))),
          if (FeedAttachment.isAudioName(file.filename)) InlineAudioPlayer(key: ValueKey(file.path), source: file.path, local: true),
        ]])),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          for (final entry in [(Icons.image_outlined, 'Foto', attach_pick.AttachmentKind.photo), (Icons.videocam_outlined, 'Video', attach_pick.AttachmentKind.video), (Icons.mic_none, 'Audio', attach_pick.AttachmentKind.audio), (Icons.attach_file, 'Allegato', attach_pick.AttachmentKind.file)])
            IconButton(tooltip: entry.$2, color: const Color(0xff176249), onPressed: _sending ? null : () => _pick(entry.$3), icon: Icon(entry.$1)),
        ]),
        ]),
      ),
    );
  }
}
