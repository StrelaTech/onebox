import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../l10n/strings.dart';
import '../models.dart';
import '../theme.dart';
import 'motion.dart';

String statusShort(VpnStatus status, OneBoxStrings s) {
  if (status.running) return s.statusRunningShort;
  if (status.starting) return s.statusStartingShort;
  if (status.error) return s.statusErrorShort;
  return s.statusStoppedShort;
}

String statusTitle(VpnStatus status, OneBoxStrings s) {
  if (status.running) return s.statusRunningTitle;
  if (status.starting) return s.statusStartingTitle;
  if (status.error) return s.statusErrorTitle;
  return s.statusStoppedTitle;
}

String statusDescription(VpnStatus status, OneBoxStrings s) {
  if (status.running) return s.statusRunningDescription;
  if (status.starting) return s.statusStartingDescription;
  if (status.error) return s.statusErrorDescription;
  return s.statusStoppedDescription;
}

/// Small pill in the top app bar.
class StatusPill extends StatefulWidget {
  const StatusPill({super.key, required this.status, required this.s});
  final VpnStatus status;
  final OneBoxStrings s;

  @override
  State<StatusPill> createState() => _StatusPillState();
}

class _StatusPillState extends State<StatusPill> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = statusColor(widget.status.state);
    final label = statusShort(widget.status, widget.s);
    final active = widget.status.running || widget.status.starting;
    if (active && Motion.enabled) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
    return AnimatedContainer(
      duration: Motion.of(const Duration(milliseconds: 320)),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: active
                ? Tween<double>(begin: 0.4, end: 1).animate(_pulse)
                : const AlwaysStoppedAnimation(1),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 5),
          AnimatedSwitcher(
            duration: Motion.of(const Duration(milliseconds: 180)),
            child: Text(
              label,
              key: ValueKey(label),
              style: context.suiTheme.textStyles.footnote2.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
