import 'package:material_ui/material_ui.dart';

import 'ui/app.dart';

void main(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  String? initialLink;
  for (final arg in args) {
    if (arg.trim().toLowerCase().startsWith('onebox://')) {
      initialLink = arg.trim();
      break;
    }
  }
  runApp(OneBoxRoot(initialLink: initialLink));
}
