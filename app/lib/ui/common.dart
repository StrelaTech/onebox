import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sui/sui.dart';

import 'motion.dart';

void showToast(BuildContext context, String text) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(text),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ),
  );
}

class SettingsScaffold extends StatelessWidget {
  const SettingsScaffold({
    super.key,
    required this.title,
    required this.onClose,
    this.actions,
    required this.child,
    this.scroll = true,
    this.horizontalPadding = 22,
  });

  final String title;
  final VoidCallback onClose;
  final Widget? actions;
  final Widget child;
  final bool scroll;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final Widget body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: child,
    );
    return ColoredBox(
      color: colors.background,
      child: Column(
        children: [
          SuiSmallTopAppBar(
            title: title,
            navigationIcon: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: SuiIconButton(
                onPressed: onClose,
                icon: const SuiIcon(SuiIcons.arrowLeft, size: 20),
              ),
            ),
            actions: actions,
          ),
          Expanded(
            child: scroll
                ? SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: body,
                  )
                : body,
          ),
        ],
      ),
    );
  }
}

/// Language is resolved inside the app state; toolbar labels are passed in
/// separately where needed. Keeps scaffold simple.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final Widget icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SuiSectionTitle(text: title, icon: icon),
        const SizedBox(height: 10),
        SuiCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [child],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class SettingsDivider extends StatelessWidget {
  const SettingsDivider({super.key, this.startIndent = 58});
  final double startIndent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: startIndent),
      child: SuiHorizontalDivider(color: context.suiColors.dividerLine),
    );
  }
}

class ToggleRow extends StatelessWidget {
  const ToggleRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle = '',
    required this.checked,
    required this.onChanged,
    this.enabled = true,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final bool checked;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return InkWell(
      onTap: enabled ? () => onChanged(!checked) : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.6,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              SuiIconTile(
                icon: icon,
                tint: checked
                    ? colors.primary
                    : colors.onSurfaceContainerVariant,
                background: checked
                    ? colors.primaryContainer
                    : colors.surfaceContainerHigh,
                size: 38,
                iconSize: 19,
                corner: 12,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 14, right: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.suiTheme.textStyles.headline2.copyWith(
                          color: colors.onSurfaceContainer,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: context.suiTheme.textStyles.footnote2.copyWith(
                            color: colors.onSurfaceContainerVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SuiSwitch(value: checked, onChanged: enabled ? onChanged : null),
            ],
          ),
        ),
      ),
    );
  }
}

class ActionRow extends StatelessWidget {
  const ActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.tint,
    this.iconBackground,
    this.trailing,
    this.showArrow = true,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? tint;
  final Color? iconBackground;
  final Widget? trailing;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            SuiIconTile(
              icon: icon,
              tint: tint ?? colors.primary,
              background: iconBackground ?? colors.primaryContainer,
              size: 38,
              iconSize: 19,
              corner: 12,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 14, right: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: context.suiTheme.textStyles.headline2.copyWith(
                        color: colors.onSurfaceContainer,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: context.suiTheme.textStyles.footnote2.copyWith(
                        color: colors.onSurfaceContainerVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (trailing != null)
              trailing!
            else if (showArrow)
              SuiIcon(
                SuiIcons.arrowRight,
                size: 18,
                color: colors.onSurfaceContainerVariant,
              ),
          ],
        ),
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });
  final Widget icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          SuiIconTile(
            icon: icon,
            tint: colors.onSurfaceContainerVariant,
            background: colors.surfaceContainerHigh,
            size: 38,
            iconSize: 19,
            corner: 12,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 14, right: 14),
              child: Text(
                title,
                style: context.suiTheme.textStyles.headline2.copyWith(
                  color: colors.onSurfaceContainer,
                ),
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.suiTheme.textStyles.footnote2.copyWith(
                color: colors.onSurfaceContainerVariant,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TextFieldRow extends StatefulWidget {
  const TextFieldRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.number = false,
    this.multiline = false,
    this.placeholder,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final String value;
  final ValueChanged<String> onChanged;
  final bool number;
  final bool multiline;
  final String? placeholder;

  @override
  State<TextFieldRow> createState() => _TextFieldRowState();
}

class _TextFieldRowState extends State<TextFieldRow> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(covariant TextFieldRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _controller.text != widget.value) {
      // Do not steal the cursor on every keystroke; only sync external resets.
      if (!_controller.text.startsWith(widget.value) &&
          widget.value.length < _controller.text.length) {
        _controller.text = widget.value;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SuiIconTile(
                icon: widget.icon,
                tint: colors.onSurfaceContainerVariant,
                background: colors.surfaceContainerHigh,
                size: 38,
                iconSize: 19,
                corner: 12,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: context.suiTheme.textStyles.headline2.copyWith(
                          color: colors.onSurfaceContainer,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.subtitle,
                        style: context.suiTheme.textStyles.footnote2.copyWith(
                          color: colors.onSurfaceContainerVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SuiTextField(
            controller: _controller,
            placeholder: widget.placeholder ?? widget.title,
            maxLines: widget.multiline ? 6 : 1,
            keyboardType: widget.number ? TextInputType.number : null,
            inputFormatters: widget.number
                ? [FilteringTextInputFormatter.digitsOnly]
                : null,
            onChanged: (v) {
              if (widget.number && !RegExp(r'^\d*$').hasMatch(v)) return;
              widget.onChanged(v);
            },
          ),
        ],
      ),
    );
  }
}

class NoticeBar extends StatelessWidget {
  const NoticeBar({super.key, required this.notice});
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return AnimatedSize(
      duration: Motion.of(const Duration(milliseconds: 220)),
      child: notice == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Container(
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    SuiIcon(SuiIcons.check, size: 14, color: colors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        notice!,
                        style: context.suiTheme.textStyles.footnote2.copyWith(
                          color: colors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// Dropdown row wrapper that uses SUI's PopupMenuButton-based row.
class AppDropdownRow extends StatelessWidget {
  const AppDropdownRow({
    super.key,
    required this.icon,
    required this.title,
    required this.selectedLabel,
    required this.options,
    this.subtitle,
  });

  final Widget icon;
  final String title;
  final String selectedLabel;
  final List<(String label, VoidCallback onSelect)> options;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return SuiDropdownRow(
      icon: icon,
      title: title,
      subtitle: subtitle,
      selectedLabel: selectedLabel,
      options: [
        for (final o in options) SuiDropdownOption(label: o.$1, onSelect: o.$2),
      ],
    );
  }
}
