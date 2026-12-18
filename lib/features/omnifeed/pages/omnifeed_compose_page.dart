import 'package:kairete/core/widgets/composer_editor.dart';
import 'package:kairete/core/widgets/inline_audio_player.dart';
import 'package:kairete/core/models/feed_attachment.dart';
import 'package:kairete/core/utils/attachment_picker.dart' as attach_pick;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kairete/features/omnifeed/controllers/omnifeed_compose_controller.dart';

class OmnifeedComposePage extends StatefulWidget {
  const OmnifeedComposePage({super.key});

  @override
  State<OmnifeedComposePage> createState() => _OmnifeedComposePageState();
}

class _OmnifeedComposePageState extends State<OmnifeedComposePage> {
  @override
  void initState() {
    super.initState();
    Get.put(OmnifeedComposeController());
  }

  @override
  void dispose() {
    if (Get.isRegistered<OmnifeedComposeController>()) {
      Get.delete<OmnifeedComposeController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<OmnifeedComposeController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuovo post'),
        actions: [
          Obx(() {
            return TextButton(
              onPressed: c.canSend.value && !c.isSending.value
                  ? c.publish
                  : null,
              child: Text(c.isSending.value ? '...' : 'Pubblica'),
            );
          }),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ComposerEditor(
                controller: c.messageCtrl,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  hintText: 'Scrivi qualcosa…',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Obx(() {
              final sending = c.isSending.value;
              return Flexible(child: ListView(shrinkWrap: true, children: [
                for (final name in c.pendingAttachments) ...[
                  Chip(label: Text(name, overflow: TextOverflow.ellipsis), onDeleted: sending ? null : () => c.removeAttachment(name)),
                  if (FeedAttachment.isAudioName(name) && c.attachmentPath(name) != null)
                    InlineAudioPlayer(key: ValueKey(name), source: c.attachmentPath(name)!, local: true),
                ],
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  for (final entry in [(Icons.image_outlined, 'Foto', attach_pick.AttachmentKind.photo), (Icons.videocam_outlined, 'Video', attach_pick.AttachmentKind.video), (Icons.mic_none, 'Audio', attach_pick.AttachmentKind.audio), (Icons.attach_file, 'Allegato', attach_pick.AttachmentKind.file)])
                    IconButton(tooltip: entry.$2, color: const Color(0xff176249), onPressed: sending ? null : () => c.pickAttachments(entry.$3), icon: Icon(entry.$1)),
                ]),
              ]));
            }),
          ],
        ),
      ),
    );
  }
}
