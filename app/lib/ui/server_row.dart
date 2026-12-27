import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../l10n/strings.dart';
import '../models.dart';
import 'motion.dart';

class ServerRow extends StatelessWidget {
  const ServerRow({
    super.key,
    required this.server,
    required this.selected,
    required this.ping,
    required this.onSelect,
    required this.onPing,
    required this.s,
    this.onEdit,
    this.onDelete,
  });

  final Server server;
  final bool selected;
  final PingState? ping;
  final VoidCallback onSelect;
  final VoidCallback onPing;
  final OneBoxStrings s;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return _HoverLift(
      builder: (context, hovered) {
        final colors = context.suiColors;
        final flag = server.flagEmoji;
        return AnimatedContainer(
          duration: Motion.of(const Duration(milliseconds: 220)),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: selected
                ? colors.secondaryContainer
                : hovered
                ? colors.surfaceContainerHigh
                : colors.surfaceContainer,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? colors.primary
                  : hovered
                  ? colors.primary.withValues(alpha: 0.35)
                  : Colors.transparent,
            ),
            boxShadow: hovered && !selected
                ? [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.12),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
            child: Row(
              children: [
                if (onEdit != null) ...[
                  Material(
                    color: colors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(6),
                    child: InkWell(
                      onTap: onEdit,
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: SuiIcon(SuiIcons.edit, size: 11, color: colors.primary),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (flag.isNotEmpty)
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? colors.primaryContainer : colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(flag, style: context.suiTheme.textStyles.headline1),
                  )
                else
                  SuiIconTile(
                    icon: SuiIcon(selected ? SuiIcons.check : SuiIcons.globe, size: 19),
                    tint: selected ? colors.primary : colors.onSurfaceVariantSummary,
                    background: selected ? colors.primaryContainer : colors.surfaceContainerHigh,
                    size: 38,
                    iconSize: 19,
                    corner: 11,
                  ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        server.nameWithoutFlag.isBlank ? server.endpoint : server.nameWithoutFlag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.suiTheme.textStyles.headline2.copyWith(
                          color: colors.onSurfaceContainer,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          SuiBadge(text: server.displayName),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              server.transport,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.suiTheme.textStyles.footnote2.copyWith(
                                color: colors.onSurfaceContainerVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                PingControl(ping: ping, onPing: onPing, s: s),
                if (onDelete != null) ...[
                  const SizedBox(width: 2),
                  SuiIconButton(
                    onPressed: onDelete,
                    icon: SuiIcon(SuiIcons.trash,
                      size: 20,
                      color: colors.onSurfaceContainerVariant,
                      semanticLabel: s.deleteServer(server.name),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
        );
      },
    );
  }
}

class _HoverLift extends StatefulWidget {
  const _HoverLift({required this.builder});
  final Widget Function(BuildContext context, bool hovered) builder;

  @override
  State<_HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<_HoverLift> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) {
        if (!_hovered) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: widget.builder(context, _hovered),
    );
  }
}

class PingControl extends StatelessWidget {
  const PingControl({super.key, required this.ping, required this.onPing, required this.s});
  final PingState? ping;
  final VoidCallback onPing;
  final OneBoxStrings s;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final p = ping;
    final inProgress = p?.inProgress ?? false;
    final Widget content;
    if (p == null) {
      content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        child: SuiIcon(SuiIcons.activity, size: 14, color: colors.onSurfaceVariantSummary),
      );
    } else if (inProgress) {
      content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SuiCircularProgressIndicator(size: 14, strokeWidth: 1.8),
            const SizedBox(width: 5),
            Text('…', style: context.suiTheme.textStyles.footnote2.copyWith(color: colors.primary)),
          ],
        ),
      );
    } else if (p.ok) {
      content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Text(
          s.pingMs(p.millis),
          style: context.suiTheme.textStyles.footnote2.copyWith(color: colors.primary),
        ),
      );
    } else {
      content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SuiIcon(SuiIcons.close, size: 14, color: colors.error),
            const SizedBox(width: 5),
            Text(s.pingFailed, style: context.suiTheme.textStyles.footnote2.copyWith(color: colors.error)),
          ],
        ),
      );
    }
    return Material(
      color: colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(9),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: inProgress ? null : onPing,
        child: AnimatedSize(
          duration: Motion.of(const Duration(milliseconds: 160)),
          child: AnimatedSwitcher(
            duration: Motion.of(const Duration(milliseconds: 180)),
            child: KeyedSubtree(
              key: ValueKey('${p?.state ?? "none"}-${p?.millis ?? 0}'),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

extension _StringBlank on String {
  bool get isBlank => trim().isEmpty;
}
