import 'package:flutter_test/flutter_test.dart';
import 'package:onebox/l10n/strings.dart';
import 'package:onebox/models.dart';

void main() {
  test('strings resolve for supported languages', () {
    for (final lang in [AppLanguage.ru, AppLanguage.en, AppLanguage.fa, AppLanguage.zh]) {
      final s = OneBoxStrings.forLanguage(lang);
      expect(s.tabMain, isNotEmpty);
      expect(s.connect, isNotEmpty);
    }
  });

  test('server display name strips flag', () {
    final srv = Server.fromJson({
      'id': 's1',
      'name': '🇳🇱 Amsterdam',
      'protocol': 'VLESS',
      'address': 'example.com',
      'port': 443,
    });
    expect(srv.flagEmoji, '🇳🇱');
    expect(srv.nameWithoutFlag, 'Amsterdam');
    expect(srv.displayName, 'VLESS');
    expect(srv.endpoint, 'example.com:443');
  });
}
