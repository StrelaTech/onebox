import 'package:flutter_test/flutter_test.dart';
import 'package:onebox/l10n/strings.dart';
import 'package:onebox/models.dart';

void main() {
  test('strings resolve for supported languages', () {
    for (final lang in [
      AppLanguage.ru,
      AppLanguage.en,
      AppLanguage.fa,
      AppLanguage.zh,
    ]) {
      final s = OneBoxStrings.forLanguage(lang);
      expect(s.tabMain, isNotEmpty);
      expect(s.connect, isNotEmpty);
    }
  });

  test('happ mode is enabled by default and explicit false is kept', () {
    expect(Settings().happMode, isTrue);
    expect(Settings.fromJson({}).happMode, isTrue);
    expect(Settings.fromJson({'happMode': false}).happMode, isFalse);
    expect(Settings.fromJson({'happMode': true}).happMode, isTrue);
  });

  test('desktop log save strings exist in all languages', () {
    for (final lang in [
      AppLanguage.ru,
      AppLanguage.en,
      AppLanguage.fa,
      AppLanguage.zh,
    ]) {
      final s = OneBoxStrings.forLanguage(lang);
      expect(s.logsSaved, isNotEmpty);
      expect(s.logsSaveFailed, isNotEmpty);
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

  test('geoip settings round-trip and strings exist', () {
    final st = Settings.fromJson({
      'geoipProvider': 'custom-1',
      'geoipCustom': [
        {
          'id': 'custom-1',
          'name': 'My GeoIP',
          'url': 'https://example.com/geoip.dat',
        },
      ],
    });
    expect(st.geoipProvider, 'custom-1');
    expect(st.geoipCustom, hasLength(1));
    expect(st.geoipCustom.first.name, 'My GeoIP');
    final json = st.toJson();
    expect(json['geoipProvider'], 'custom-1');
    expect(json['geoipCustom'], isA<List>());
    for (final lang in [
      AppLanguage.ru,
      AppLanguage.en,
      AppLanguage.fa,
      AppLanguage.zh,
    ]) {
      final s = OneBoxStrings.forLanguage(lang);
      expect(s.geoipSource, isNotEmpty);
      expect(s.geoipAddCustom, isNotEmpty);
      expect(s.geoipRefresh, isNotEmpty);
      expect(s.geositeSource, isNotEmpty);
      expect(s.geositeAddCustom, isNotEmpty);
      expect(s.geositeRefresh, isNotEmpty);
    }
  });
}
