import 'package:flutter/material.dart';
import 'package:kairete/config/app_config.dart';
import 'package:kairete/features/resources/widgets/resource_reaction_button.dart';
import 'package:kairete/features/resources/pages/resource_detail_page.dart';
import 'package:kairete/features/forum/pages/thread_detail_page.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:kairete/core/theme/app_theme.dart';
import 'package:kairete/features/feed/widgets/feed_card_widgets.dart';
import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';
import 'package:kairete/features/omnifeed/utils/omnifeed_time.dart';

/// XFRM cards share the existing feed shell, without treating review votes as
/// like/reactions or submitting resource IDs to unrelated newsfeed endpoints.
class OmnifeedResourceCard extends StatelessWidget {
  const OmnifeedResourceCard({
    super.key,
    required this.item,
    this.onAuthorTap,
  });

  final OmnifeedItem item;
  final VoidCallback? onAuthorTap;

  static Uri? _safeUri(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    final value = Uri.tryParse(url.trim());
    if (value == null) return null;
    final uri = Uri.parse('https://kairete.net/').resolveUri(value);
    final allowedHost = const ['kairete.net', 'www.kairete.net'].contains(uri.host);
    if (uri.scheme != 'https' ||
        !allowedHost ||
        uri.userInfo.isNotEmpty ||
        (uri.hasPort && uri.port != 443)) {
      return null;
    }
    return uri;
  }

  /// Native details; external navigation remains only for downloads.
  Future<void> _open(BuildContext context, String? url) async {
    final data = item.resourceData;
    if (data != null && data.resourceId > 0 && url != data.downloadUrl) {
      final review = item.resolvedContentType == 'resource_review';
      if (!review && url == data.commentsUrl && data.discussionThreadId > 0) {
        await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ThreadDetailPage(
            threadId: data.discussionThreadId,
            forumTitle: item.contentTitle,
          ),
        ));
        return;
      }
      final selectedReview = review && (url == item.viewUrl || url == data.commentsUrl);
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ResourceDetailPage(
          resourceId: data.resourceId,
          reviewId: selectedReview ? data.ratingId : null,
          initialReviews: selectedReview || url == data.reviewsUrl,
          discussionThreadId: data.discussionThreadId,
          downloadUrl: data.downloadUrl,
        ),
      ));
      return;
    }
    await _openWeb(context, url);
  }

  Future<void> _openWeb(BuildContext context, String? url) async {
    final uri = _safeUri(url);
    if (uri == null) return;
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Show a user-friendly error, never a raw platform exception.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossibile aprire il contenuto.')),
      );
    }
  }

  Widget _link(BuildContext context, String label, String? url,
      {IconData? icon, bool webOnly = false}) {
    return TextButton(
      onPressed: _safeUri(url) == null ? null : () => webOnly ? _openWeb(context, url) : _open(context, url),
      style: TextButton.styleFrom(
        backgroundColor: AppTheme.brandPrimary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppTheme.cardBorder,
        disabledForegroundColor: AppTheme.textSecondary,
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14),
            const SizedBox(width: 4),
          ],
          Text(label),
        ],
      ),
    );
  }

  Widget _titleLink(BuildContext context, String title, String? url) {
    return InkWell(
      onTap: _safeUri(url) == null ? null : () => _open(context, url),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppTheme.brandPrimary,
        ),
      ),
    );
  }

  Widget _stars(double value, {double size = 14}) {
    final rating = value.isFinite ? value.clamp(0, 5).toDouble() : 0.0;
    return Semantics(
      label: 'Valutazione ${rating.toStringAsFixed(1)} su 5',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(5, (i) {
          final remaining = rating - i;
          return Icon(
            remaining >= 1
                ? Icons.star
                : remaining >= 0.5
                    ? Icons.star_half
                    : Icons.star_border,
            size: size,
            color: remaining > 0
                ? const Color(0xFFED940C)
                : const Color(0xFFBDBDBD),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = item.resourceData;
    if (data == null) return const SizedBox.shrink();

    final review = item.resolvedContentType == 'resource_review';
    final title = item.contentTitle?.trim().isNotEmpty == true
        ? item.contentTitle!.trim()
        : 'Risorsa';
    final nickname = item.author?.username ?? 'Utente';
    final date = formatOmnifeedCardDate(item.itemDate);
    final preview = item.messagePlainText?.trim() ?? '';
    const meta = TextStyle(fontSize: 11, color: AppTheme.textSecondary);
    final resourceUrl = data.resourceUrl ?? item.viewUrl;

    return FeedCardShell(
      header: ColoredBox(
        color: AppTheme.feedItemChromeBg,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              FeedCardAvatar(
                url: item.author?.avatarUrl,
                name: nickname,
                size: 32,
                onTap: onAuthorTap,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        InkWell(
                          onTap: onAuthorTap,
                          child: Text(
                            nickname,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.brandPrimary,
                            ),
                          ),
                        ),
                        if (review) ...[
                          const Text('ha recensito',
                              style: TextStyle(fontSize: 12)),
                          _titleLink(context, title, resourceUrl),
                        ] else if (item.categoryLabel?.isNotEmpty == true) ...[
                          const Text('›', style: meta),
                          Text(item.categoryLabel!,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.brandPrimary,
                                fontWeight: FontWeight.w600,
                              )),
                        ],
                      ],
                    ),
                    Wrap(
                      spacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (date.isNotEmpty) Text(date, style: meta),
                        if (review) _stars(data.rating, size: 13),
                        if (review && data.version.isNotEmpty)
                          Text('· Versione ${data.version}', style: meta),
                        if (!review) ...[
                          Text('· ${data.viewCount} visite', style: meta),
                          Text('· ${data.downloadCount} download', style: meta),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: InkWell(
        onTap: _safeUri(item.viewUrl) == null
            ? null
            : () => _open(context, item.viewUrl),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!review) ...[
                Wrap(
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _titleLink(context, title, resourceUrl),
                    if (data.version.isNotEmpty)
                      Text(data.version, style: meta),
                  ],
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _stars(data.rating),
                    Text('(${data.reviewCount} recensioni)', style: meta),
                  ],
                ),
                if (preview.isNotEmpty) const SizedBox(height: 4),
              ],
              if (preview.isNotEmpty)
                Text(
                  data.previewHasMore ? '$preview…' : preview,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textPrimary,
                    height: 1.35,
                  ),
                ),
              if (data.previewHasMore)
                Align(
                  alignment: Alignment.centerRight,
                  child: _titleLink(context, 'Continua', item.viewUrl),
                ),
              if (!review && data.reactionCount > 0) ...[
                const SizedBox(height: 4),
                Text('${data.reactionCount} reazioni', style: meta),
              ],
            ],
          ),
        ),
      ),
      footer: ColoredBox(
        color: AppTheme.feedItemChromeBg,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Wrap(
            spacing: 5,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (review) ...[
                if (data.votingSupported)
                  Text('Utilità: ${data.voteScore}', style: meta),
                if (data.canVote)
                  _link(context, 'Vota', item.viewUrl, webOnly: true),
                if (_safeUri(data.commentsUrl) != null)
                  _link(context, 'Commenti', data.commentsUrl),
                _link(context, 'Vedi risorsa', resourceUrl),
              ] else ...[
                if (data.discussionThreadId > 0)
                  _link(context, 'Commenti (${item.commentCount})',
                      data.commentsUrl),
                if (!AppConfig.isTenantApp) ResourceReactionButton(
                  key: ValueKey(item.itemId),
                  target: {'kind': 'resource', 'resource_id': data.resourceId},
                  canReact: data.canReact,
                  count: data.reactionCount,
                  reactionId: item.visitorReactionId ?? 0,
                ),
                _link(context, 'Recensioni (${data.reviewCount})',
                    data.reviewsUrl),
                if (data.canDownload && _safeUri(data.downloadUrl) != null)
                  _link(context, 'Download', data.downloadUrl,
                      icon: Icons.download),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
