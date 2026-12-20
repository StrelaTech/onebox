import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Vector icon from the StrelaTech icon set shipped with SUI.
///
/// Icons are tinted with the ambient [IconTheme] color and sized like a
/// regular Material [Icon], so they can be dropped into existing widgets.
class SuiIcon extends StatelessWidget {
  const SuiIcon(
    this.name, {
    super.key,
    this.size,
    this.color,
    this.filled = false,
    this.semanticLabel,
  });

  /// File name without `.svg` (for example `home` or `arrow-left`).
  final String name;
  final double? size;
  final Color? color;

  /// Use the filled variant from `assets/icons/filled` instead of outline.
  final bool filled;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final effectiveSize = size ?? iconTheme.size ?? 24;
    final effectiveColor = color ?? iconTheme.color ?? Colors.black;
    final folder = filled ? 'filled' : 'outline';
    return SvgPicture.asset(
      'assets/icons/$folder/$name.svg',
      package: 'sui',
      width: effectiveSize,
      height: effectiveSize,
      colorFilter: ColorFilter.mode(effectiveColor, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}

/// Names of icons available in [SuiIcon].
abstract final class SuiIcons {
  static const activity = 'activity';
  static const alert = 'alert';
  static const arrowDown = 'arrow-down';
  static const arrowLeft = 'arrow-left';
  static const arrowRight = 'arrow-right';
  static const arrowUp = 'arrow-up';
  static const battery = 'battery';
  static const bell = 'bell';
  static const bellOff = 'bell-off';
  static const bluetooth = 'bluetooth';
  static const bookmark = 'bookmark';
  static const calendar = 'calendar';
  static const camera = 'camera';
  static const chat = 'chat';
  static const check = 'check';
  static const clock = 'clock';
  static const close = 'close';
  static const cloud = 'cloud';
  static const cloudOff = 'cloud-off';
  static const code = 'code';
  static const database = 'database';
  static const download = 'download';
  static const edit = 'edit';
  static const eye = 'eye';
  static const file = 'file';
  static const filter = 'filter';
  static const folder = 'folder';
  static const gauge = 'gauge';
  static const globe = 'globe';
  static const home = 'home';
  static const info = 'info';
  static const key = 'key';
  static const link = 'link';
  static const mapPin = 'map-pin';
  static const moon = 'moon';
  static const pause = 'pause';
  static const play = 'play';
  static const plus = 'plus';
  static const power = 'power';
  static const refresh = 'refresh';
  static const resize = 'resize';
  static const search = 'search';
  static const send = 'send';
  static const server = 'server';
  static const settings = 'settings';
  static const share = 'share';
  static const shield = 'shield';
  static const smartphone = 'smartphone';
  static const sun = 'sun';
  static const terminal = 'terminal';
  static const timer = 'timer';
  static const trash = 'trash';
  static const upload = 'upload';
  static const wifi = 'wifi';
  static const zap = 'zap';
}
