import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' as pui_icons;
import 'package:prism_ui/prism_ui.dart' as pui;

class PrismUiLocalizations implements pui.UiLocalizations {
  const PrismUiLocalizations();

  static const LocalizationsDelegate<pui.UiLocalizations> delegate =
      _PrismUiLocalizationsDelegate();

  @override
  String get back => '返回';

  @override
  String get cancel => '取消';

  @override
  String get clearSearch => '清除搜索';

  @override
  String get close => '关闭';

  @override
  String get copy => '复制';

  @override
  String get cut => '剪切';

  @override
  String get dialog => '对话框';

  @override
  String get hidePassword => '隐藏密码';

  @override
  String get more => '更多';

  @override
  String get noSearchResults => '无匹配结果';

  @override
  String get paste => '粘贴';

  @override
  String get reset => '重置';

  @override
  String get select => '选择';

  @override
  String get search => '搜索';

  @override
  String get selectAll => '全选';

  @override
  String get showLess => '收起';

  @override
  String get showMore => '展开';

  @override
  String get showPassword => '显示密码';

  @override
  String get sort => '排序';

  @override
  String get submit => '确认';
}

class _PrismUiLocalizationsDelegate
    extends LocalizationsDelegate<pui.UiLocalizations> {
  const _PrismUiLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<pui.UiLocalizations> load(Locale locale) =>
      SynchronousFuture<pui.UiLocalizations>(const PrismUiLocalizations());

  @override
  bool shouldReload(_PrismUiLocalizationsDelegate old) => false;
}

abstract final class PrismGlyphs {
  static const vault = pui_icons.Glyph([
    pui_icons.GlyphPolyline([
      pui_icons.GlyphVertex(12, 3.2, 1.2),
      pui_icons.GlyphVertex(19.2, 6.1, 1.6),
      pui_icons.GlyphVertex(18.6, 13.0, 2.4),
      pui_icons.GlyphVertex(12, 20.6, 1.4),
      pui_icons.GlyphVertex(5.4, 13.0, 2.4),
      pui_icons.GlyphVertex(4.8, 6.1, 1.6),
    ], closed: true),
    pui_icons.GlyphCircle(
      12,
      10.4,
      1.8,
      role: pui_icons.GlyphRole.detail,
    ),
    pui_icons.GlyphPolyline([
      pui_icons.GlyphVertex(12, 12.2),
      pui_icons.GlyphVertex(12, 14.9),
    ], role: pui_icons.GlyphRole.detail),
  ]);

  static const graph = pui_icons.Glyph([
    pui_icons.GlyphCircle(12, 5.6, 2.5),
    pui_icons.GlyphCircle(5.8, 17.2, 2.5),
    pui_icons.GlyphCircle(18.2, 17.2, 2.5),
    pui_icons.GlyphLink(Offset(12, 5.6), Offset(5.8, 17.2), 2.5),
    pui_icons.GlyphLink(Offset(12, 5.6), Offset(18.2, 17.2), 2.5),
    pui_icons.GlyphLink(Offset(5.8, 17.2), Offset(18.2, 17.2), 2.5),
  ]);

  static const toolsClean = pui_icons.Glyph([
    pui_icons.GlyphCircle(12, 12, 8.6),
    pui_icons.GlyphPolyline([
      pui_icons.GlyphVertex(8.3, 12.2),
      pui_icons.GlyphVertex(11.0, 14.9, 0.4),
      pui_icons.GlyphVertex(16.0, 9.3),
    ], role: pui_icons.GlyphRole.detail),
  ]);

  static const toolsAlert = pui_icons.Glyph([
    pui_icons.GlyphCircle(12, 12, 8.6),
    pui_icons.GlyphPolyline([
      pui_icons.GlyphVertex(8.3, 12.2),
      pui_icons.GlyphVertex(11.0, 14.9, 0.4),
      pui_icons.GlyphVertex(16.0, 9.3),
    ], role: pui_icons.GlyphRole.detail),
    pui_icons.GlyphCircle(
      19.3,
      4.7,
      2.1,
      role: pui_icons.GlyphRole.detail,
      solid: true,
    ),
  ]);

  static pui_icons.Glyph tools({bool hasAlert = false}) =>
      hasAlert ? toolsAlert : toolsClean;

  static const settings = pui_icons.Glyph([
    pui_icons.GlyphPolyline([
      pui_icons.GlyphVertex(4.5, 6.5),
      pui_icons.GlyphVertex(7.3, 6.5),
    ], role: pui_icons.GlyphRole.line),
    pui_icons.GlyphCircle(9.6, 6.5, 2.0),
    pui_icons.GlyphPolyline([
      pui_icons.GlyphVertex(11.9, 6.5),
      pui_icons.GlyphVertex(19.5, 6.5),
    ], role: pui_icons.GlyphRole.line),
    pui_icons.GlyphPolyline([
      pui_icons.GlyphVertex(4.5, 12.0),
      pui_icons.GlyphVertex(12.2, 12.0),
    ], role: pui_icons.GlyphRole.line),
    pui_icons.GlyphCircle(14.5, 12.0, 2.0),
    pui_icons.GlyphPolyline([
      pui_icons.GlyphVertex(16.8, 12.0),
      pui_icons.GlyphVertex(19.5, 12.0),
    ], role: pui_icons.GlyphRole.line),
    pui_icons.GlyphPolyline([
      pui_icons.GlyphVertex(4.5, 17.5),
      pui_icons.GlyphVertex(7.3, 17.5),
    ], role: pui_icons.GlyphRole.line),
    pui_icons.GlyphCircle(9.6, 17.5, 2.0),
    pui_icons.GlyphPolyline([
      pui_icons.GlyphVertex(11.9, 17.5),
      pui_icons.GlyphVertex(19.5, 17.5),
    ], role: pui_icons.GlyphRole.line),
  ]);
}
