import 'package:flutter/material.dart';
import 'package:kairete/core/theme/app_theme.dart';
import 'package:kairete/features/feed/widgets/feed_card_widgets.dart';
import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';
import 'package:kairete/features/omnifeed/utils/omnifeed_time.dart';
import 'package:kairete/features/resources/pages/resources_page.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// XFRM resource and review feed cards, using Kairete's web header/footer.
class OmnifeedResourceCard extends StatelessWidget {
  const OmnifeedResourceCard({super.key, required this.item, this.onAuthorTap});
  final OmnifeedItem item;
  final VoidCallback? onAuthorTap;

  bool get _review => item.resolvedContentType == 'resource_review';

  static Uri? safeUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final value = Uri.tryParse(raw.trim());
    if (value == null) return null;
    final uri = Uri.parse('https://kairete.net/').resolveUri(value);
    if (uri.scheme != 'https' || uri.userInfo.isNotEmpty ||
        (uri.hasPort && uri.port != 443) ||
        !const ['kairete.net', 'www.kairete.net', 'lagrandeitalia.net',
          'www.lagrandeitalia.net'].contains(uri.host)) return null;
    return uri;
  }

  void _open(BuildContext context, {bool reviews = false, bool selected = false, bool comments = false}) {
    final data = item.resourceData;
    if (data == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ResourceDetailPage(
        resourceId: data.resourceId, initialReviews: reviews, initialComments: comments,
        discussionThreadId: data.discussionThreadId,
        reviewId: selected && data.ratingId > 0 ? data.ratingId : null,
      ),
    ));
  }

  void _comments(BuildContext context) {
    final data = item.resourceData!;
    if (data.discussionThreadId <= 0) return;
    _open(context, comments: true);
  }

  Future<void> _download(BuildContext context) async {
    final url = safeUrl(item.resourceData?.downloadUrl);
    if (url == null) return;
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Download non disponibile.')));
    }
  }

  static const _meta = TextStyle(fontSize: 11, color: AppTheme.textSecondary);
  static Widget stars(double raw, {double size = 14}) {
    final rating = raw.isFinite ? raw.clamp(0, 5).toDouble() : 0.0;
    return Semantics(label: 'Valutazione ${rating.toStringAsFixed(1)} su 5',
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (int i = 1; i <= 5; i++)
          Icon(rating >= i ? Icons.star : rating >= i - .5 ? Icons.star_half : Icons.star_border,
              size: size, color: const Color(0xFFEB9516)),
      ]));
  }

  Widget _counter(Widget child) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
    decoration: BoxDecoration(color: Colors.white,
      border: Border.all(color: AppTheme.cardBorder), borderRadius: BorderRadius.circular(2)),
    child: child,
  );

  Widget _count(IconData icon, int count) => _counter(Row(
    mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: AppTheme.textSecondary),
      const SizedBox(width: 3), Text('$count', style: _meta),
    ]));

  Widget _action(String label, VoidCallback? tap, {required IconData icon, Color? fill,
    Color? color, int? count}) {
    return Tooltip(message: label, child: OutlinedButton(
      onPressed: tap,
      style: OutlinedButton.styleFrom(
        foregroundColor: color ?? (fill == null ? AppTheme.brandPrimary : Colors.white),
        backgroundColor: fill ?? Colors.white,
        disabledForegroundColor: AppTheme.textSecondary,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        minimumSize: const Size(40, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        side: BorderSide(color: fill ?? AppTheme.cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 18),
        if (count != null) ...[const SizedBox(width: 3), Text('$count')],
      ]),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final d = item.resourceData!;
    final title = item.contentTitle?.trim().isNotEmpty == true ? item.contentTitle! : 'Risorsa';
    final nickname = item.author?.username ?? 'Utente';
    final date = formatOmnifeedCardDate(item.itemDate);
    final open = () => _open(context, reviews: _review, selected: _review);
    final viewResource = () => _open(context);
    final url = safeUrl(item.viewUrl) ?? safeUrl(d.resourceUrl);
    final share = url == null ? null : () {
      SharePlus.instance.share(ShareParams(text: url.toString()));
    };

    return FeedCardShell(
      header: FeedCardHeaderBar(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FeedCardAvatar(url: item.author?.avatarUrl, name: nickname, onTap: onAuthorTap),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            InkWell(onTap: onAuthorTap, child: Text(nickname,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.authorName))),
            if (_review) ...[
              const Text('ha recensito', style: _meta),
              InkWell(onTap: viewResource, child: Text(title,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.brandPrimary))),
            ] else if (item.categoryLabel?.isNotEmpty == true) ...[
              const Text('›', style: _meta),
              Text(item.categoryLabel!, style: TextStyle(fontSize: 14,
                fontWeight: FontWeight.w600, color: AppTheme.brandPrimary)),
            ],
          ]),
          const SizedBox(height: 3),
          Wrap(spacing: 3, runSpacing: 3, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (date.isNotEmpty) Text(date, style: _meta),
            if (_review) ...[
              stars(d.rating),
              if (d.version.isNotEmpty) Text('Versione: ${d.version}', style: _meta),
            ] else ...[
              _count(Icons.visibility_outlined, d.viewCount),
              _count(Icons.file_download_outlined, d.downloadCount),
              InkWell(onTap: () => _open(context, reviews: true), child: _counter(Wrap(
                spacing: 3, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  stars(d.rating, size: 12),
                  Text('${d.rating.toStringAsFixed(1)} (${d.reviewCount} recensioni)', style: _meta),
                ],
              ))),
            ],
          ]),
        ])),
      ])),
      body: InkWell(onTap: open, child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!_review) ...[
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              FeedCardAvatar(url: safeUrl(d.iconUrl)?.toString(),
                name: title, size: 30, onTap: open),
              const SizedBox(width: 6),
              Expanded(child: Wrap(spacing: 5, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(title, style: const TextStyle(fontSize: 17,
                  fontWeight: FontWeight.w700, color: Colors.black)),
                if (d.version.isNotEmpty) Text(d.version, style: _meta),
              ])),
            ]),
            if (item.tags.isNotEmpty) FeedCardTagsContinueRow(tags: item.tags, embeddedInBody: true),
            const SizedBox(height: 8),
          ],
          if (item.displayBody.isNotEmpty)
            Text(item.displayBody, style: const TextStyle(fontSize: 15, height: 1.35, color: Colors.black)),
          if (d.previewHasMore || item.displayBody.isEmpty)
            FeedCardDetailLink(onTap: open),
        ]),
      )),
      footer: ColoredBox(color: AppTheme.feedItemChromeBg,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
          child: Wrap(spacing: 4, runSpacing: 4, alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (_review) ...[
                if (d.votingSupported) Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.keyboard_arrow_up, size: 17, color: AppTheme.textSecondary),
                  Text('${d.voteScore}', style: _meta),
                  const Icon(Icons.keyboard_arrow_down, size: 17, color: AppTheme.textSecondary),
                ]),
                _action('Recensione', open, icon: Icons.star_outline),
                _action('Vedi risorsa', viewResource, icon: Icons.open_in_new, fill: AppTheme.brandPrimary),
              ] else ...[
                _action('Commenti (${item.commentCount})',
                  d.discussionThreadId > 0 ? () => _comments(context) : null,
                  icon: Icons.forum_outlined, count: item.commentCount),
                _action('Recensioni (${d.reviewCount})',
                  () => _open(context, reviews: true), icon: Icons.star_border, count: d.reviewCount, fill: AppTheme.brandPrimary),
                // The exported mobile API has no XFRM reaction mutation. Never
                // submit these IDs to the profile-post/thread reaction route.
                _action(item.reactionScore > 0 ? 'Like ${item.reactionScore}' : 'Like',
                  null, icon: Icons.thumb_up_outlined, count: item.reactionScore),
                if (d.canDownload && safeUrl(d.downloadUrl) != null)
                  _action('Download', () => _download(context), icon: Icons.file_download_outlined,
                    fill: AppTheme.brandPrimary),
              ],
              if (share != null) _action('Social', share, icon: Icons.share_outlined, fill: const Color(0xFFC52A2A)),
            ]),
        ),
      ),
    );
  }
}

