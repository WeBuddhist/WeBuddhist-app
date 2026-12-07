import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/theme/app_theme.dart';
import 'package:flutter_pecha/core/theme/font_config.dart';
import 'package:flutter_pecha/core/theme/simplified_chinese.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('finds every character issue 1148 showed in the wrong font', () {
    for (final char in '军诱摇数为证时诚赞叹顶岁萨满'.split('')) {
      expect(hasSimplifiedChinese(char), isTrue, reason: char);
    }
  });

  test('Traditional, shared and other text is not Simplified', () {
    for (final text in [
      null,
      '',
      'Praise',
      'བོད་ཡིག',
      '魔箭雨美女',
      '軍誘搖數為證時誠讚嘆頂歲薩滿',
      '<p>皈依發心</p>',
    ]) {
      expect(hasSimplifiedChinese(text), isFalse, reason: '$text');
    }
  });

  test('the code decides, then the text of Chinese content', () {
    for (final code in ['zh-Hans', 'zh-hans', 'zh_Hans', 'zh-Hans-CN']) {
      expect(AppFontConfig.isSimplifiedChinese(code), isTrue, reason: code);
    }
    for (final code in ['zh', 'zh-Hant', 'en', null]) {
      expect(AppFontConfig.isSimplifiedChinese(code), isFalse, reason: code);
    }
    expect(AppFontConfig.isSimplifiedChinese('ZH', text: '军'), isTrue);
    expect(AppFontConfig.isSimplifiedChinese('zh', text: '軍'), isFalse);
    expect(AppFontConfig.isSimplifiedChinese('en', text: '军'), isFalse);
  });

  testWidgets('each Chinese locale has its own UI font', (_) async {
    const hans = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans');
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      expect(
        theme(hans).textTheme.bodyMedium?.fontFamily,
        contains('NotoSansSC'),
      );
      expect(
        theme(const Locale('zh')).textTheme.bodyMedium?.fontFamily,
        contains('NotoSansTC'),
      );
    }
  });
}
