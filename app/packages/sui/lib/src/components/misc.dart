import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens/tokens.dart';
import 'surface.dart';

/// Small icon in a coloured square — shared by cards and list rows.
class SuiIconTile extends StatelessWidget {
  const SuiIconTile({
    super.key,
    required this.icon,
    required this.tint,
    required this.background,
    this.size = 38,
    this.iconSize = 19,
    this.corner = 12,
  });

  final Widget icon;
  final Color tint;
  final Color background;
  final double size;
  final double iconSize;
  final double corner;

  @override
  Widget build(BuildContext context) {
    return SuiSurface(
      color: background,
      borderRadius: BorderRadius.circular(corner),
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: IconTheme.merge(
            data: IconThemeData(color: tint, size: iconSize),
            child: icon,
          ),
        ),
      ),
    );
  }
}

/// Section caption above a card.
class SuiSectionTitle extends StatelessWidget {
  const SuiSectionTitle({super.key, required this.text, this.icon, this.color});

  final String text;
  final Widget? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = context.suiTheme;
    final tint = color ?? theme.colors.onBackgroundVariant;
    final style = theme.textStyles.footnote1.copyWith(
      fontWeight: FontWeight.w600,
      letterSpacing: 0.5,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          IconTheme.merge(
            data: IconThemeData(color: tint, size: 14),
            child: icon!,
          ),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Text(
            text.toUpperCase(),
            style: style.copyWith(color: tint),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Small badge for protocol, transport or status labels.
class SuiBadge extends StatelessWidget {
  const SuiBadge({super.key, required this.text, this.color, this.background});

  final String text;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final theme = context.suiTheme;
    final colors = theme.colors;

    return SuiSurface(
      color: background ?? colors.primaryContainer,
      borderRadius: BorderRadius.circular(SuiTokens.radius.sm),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Text(
        text,
        style: theme.textStyles.footnote2.copyWith(
          color: color ?? colors.onPrimaryContainer,
        ),
        maxLines: 1,
      ),
    );
  }
}

/// Inline hint row with an icon.
class SuiInlineMessage extends StatelessWidget {
  const SuiInlineMessage({
    super.key,
    required this.text,
    required this.icon,
    required this.color,
  });

  final String text;
  final Widget icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = context.suiTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconTheme.merge(
          data: IconThemeData(color: color, size: 14),
          child: icon,
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            text,
            style: theme.textStyles.footnote2.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
