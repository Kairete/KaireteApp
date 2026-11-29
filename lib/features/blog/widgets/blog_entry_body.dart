import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:kairete/core/theme/app_theme.dart';
import 'package:kairete/features/blog/models/blog_entry.dart';

/// Corpo articolo con HTML web e thumbnail tra titolo e testo.
class BlogEntryBody extends StatelessWidget {
  const BlogEntryBody({super.key, required this.entry, this.onVipTap});

  final BlogEntry entry;
  final VoidCallback? onVipTap;

  @override
  Widget build(BuildContext context) {
    final thumbnail = entry.thumbnailUrl;
    final html = entry.messageParsed?.trim().isNotEmpty == true
        ? entry.messageParsed!
        : '<p>${entry.messagePlainText ?? ''}</p>';

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (entry.title?.trim().isNotEmpty == true) ...[
            Text(
              entry.title!,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppTheme.accent,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (thumbnail != null && thumbnail.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: CachedNetworkImage(
                imageUrl: thumbnail,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Html(
            data: html,
            style: {
              'body': Style(
                margin: Margins.zero,
                padding: HtmlPaddings.zero,
                fontSize: FontSize(15),
                lineHeight: LineHeight(1.35),
                color: Colors.black,
              ),
              'p': Style(margin: Margins.only(bottom: 12)),
            },
          ),
          if (entry.isPaidContent && !entry.canViewFull) ...[
            const SizedBox(height: 14),
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.07),
                border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.35),
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lock_outline,
                            color: AppTheme.primary, size: 20),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Contenuto riservato agli abbonati VIP',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'L’anteprima è gratuita. L’accesso completo dipende '
                      'dall’abbonamento associato al tuo account Kairete.',
                    ),
                    if (entry.vipCostPhrase?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 6),
                      Text(entry.vipCostPhrase!,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                    if (onVipTap != null) ...[
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: onVipTap,
                        icon: const Icon(Icons.workspace_premium_outlined),
                        label: const Text('Scopri le offerte VIP'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
