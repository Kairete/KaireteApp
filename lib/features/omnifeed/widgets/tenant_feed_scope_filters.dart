import 'package:flutter/material.dart';
import 'package:kairete/core/theme/app_theme.dart';

/// Barra compatta per la newsfeed del gruppo sociale mappato al tenant.
/// Le icone restano riconoscibili sui telefoni stretti; tooltip e semantics
/// mantengono accessibili le etichette complete.
class TenantFeedScopeFilters extends StatelessWidget {
  const TenantFeedScopeFilters({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.sortMode,
    required this.onSortChanged,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final String sortMode;
  final ValueChanged<String> onSortChanged;

  @override
  Widget build(BuildContext context) {
    final isLastComment =
        sortMode == 'last_comment' || sortMode == 'last_activity';
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppTheme.cardBorder, width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          children: [
            _ScopeIconButton(
              label: 'Tutto',
              icon: Icons.view_stream_outlined,
              active: selectedIndex == 0,
              onTap: () => onSelected(0),
            ),
            const SizedBox(width: 6),
            _ScopeIconButton(
              label: 'Seguiti',
              icon: Icons.people_alt_outlined,
              active: selectedIndex == 1,
              onTap: () => onSelected(1),
            ),
            const Spacer(),
            Tooltip(
              message: 'Ordina: ${isLastComment ? 'Ultimo commento' : 'Data di apertura'}',
              child: PopupMenuButton<String>(
                tooltip: 'Ordina la newsfeed',
                initialValue: isLastComment ? 'last_comment' : 'post_date',
                onSelected: onSortChanged,
                itemBuilder: (context) => [
                  CheckedPopupMenuItem<String>(
                    value: 'last_comment',
                    checked: isLastComment,
                    child: const Text('Ultimo commento'),
                  ),
                  CheckedPopupMenuItem<String>(
                    value: 'post_date',
                    checked: !isLastComment,
                    child: const Text('Data di apertura'),
                  ),
                ],
                child: Semantics(
                  button: true,
                  label: 'Ordinamento: ${isLastComment ? 'Ultimo commento' : 'Data di apertura'}',
                  child: Container(
                    height: 36,
                    width: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppTheme.cardBorder),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isLastComment
                              ? Icons.forum_outlined
                              : Icons.calendar_month_outlined,
                          size: 19,
                          color: AppTheme.primary,
                        ),
                        const Icon(
                          Icons.arrow_drop_down,
                          size: 18,
                          color: AppTheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScopeIconButton extends StatelessWidget {
  const _ScopeIconButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        selected: active,
        child: Material(
          color: active
              ? AppTheme.primary.withValues(alpha: 0.12)
              : Colors.white,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: 38,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: active ? AppTheme.primary : AppTheme.cardBorder,
                  width: active ? 2 : 1,
                ),
              ),
              child: Icon(
                icon,
                color: active ? AppTheme.primary : AppTheme.textSecondary,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
