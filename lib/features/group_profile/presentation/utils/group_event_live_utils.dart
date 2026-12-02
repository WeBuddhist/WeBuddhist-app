import 'package:flutter_pecha/core/constants/app_config.dart';
import 'package:flutter_pecha/core/utils/get_language.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

abstract final class GroupEventLiveUtils {
  /// The app's own stream languages, in menu order. A stream in any other
  /// language is listed after them.
  static const List<String> languages = [
    AppConfig.englishLanguageCode,
    AppConfig.tibetanLanguageCode,
    AppConfig.chineseLanguageCode,
  ];

  /// Short labels for the language pill.
  static const Map<String, String> languageLabels = {
    AppConfig.englishLanguageCode: 'En',
    AppConfig.tibetanLanguageCode: 'བོད',
    AppConfig.chineseLanguageCode: '中文',
  };

  /// The stream starts on the content language when it is one of
  /// [languages]; [pickLanguage] corrects it once the event's own list is in.
  static String initialLanguage(String contentLanguage) {
    final code = contentLanguage.trim().toLowerCase();
    return languages.contains(code) ? code : AppConfig.englishLanguageCode;
  }

  /// Languages the event streams in: those of its YouTube links, each once,
  /// lower-case. [languages] come first in their order, then the rest in
  /// link order.
  static List<String> streamLanguages(GroupEvent event) {
    final links =
        event.youtube.where((link) => link.url.trim().isNotEmpty).toList()
          ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    final codes = <String>{
      for (final link in links)
        if ((link.language ?? '').trim().isNotEmpty)
          link.language!.trim().toLowerCase(),
    };
    return [
      ...languages.where(codes.contains),
      ...codes.where((code) => !languages.contains(code)),
    ];
  }

  /// [current] when the event streams in it, or while its languages are not
  /// known yet; otherwise English, else the first language it has.
  static String pickLanguage(List<String> available, String current) {
    if (available.isEmpty || available.contains(current)) return current;
    if (available.contains(AppConfig.englishLanguageCode)) {
      return AppConfig.englishLanguageCode;
    }
    return available.first;
  }

  /// Pill label: the short form for the app's languages, else the code.
  static String shortLabel(String code) {
    final label = languageLabels[code];
    if (label != null) return label;
    if (code.isEmpty) return code;
    return code[0].toUpperCase() + code.substring(1);
  }

  /// Menu label: the language's name in its own script, else the code.
  static String menuLabel(String code) =>
      getNativeLanguageName(code) ?? code.toUpperCase();

  static final _liveWord = RegExp(r'\blive\b', caseSensitive: false);

  /// Whole-word match, so labels like "Delivered" do not count as live.
  static bool isLiveLabel(String? label) =>
      label != null && _liveWord.hasMatch(label);

  /// How long past its start an event is still treated as on when it has no
  /// end of its own. One occurrence of a recurring event is bounded the same
  /// way.
  static const liveGrace = Duration(hours: 6);

  /// When the event ends, or null to fall back to [liveGrace]. A recurring
  /// event's end date closes the whole series, not the occurrence on screen.
  static DateTime? liveEndOf(GroupEvent event) {
    if (event.isRecurring) return null;
    final start = event.startDate;
    final end = event.endDate;
    if (end == null || (start != null && !end.isAfter(start))) return null;
    return end;
  }

  /// Whether the event is over at [now]. The stream link stays on the event
  /// afterwards, so this, not a missing link, says the stream has ended. A
  /// recurring event never counts as over: its dates span the series.
  static bool hasEnded(GroupEvent event, DateTime now) {
    if (event.isRecurring) return false;
    final start = event.startDate;
    if (start == null) return false;
    return !now.isBefore(liveEndOf(event) ?? start.add(liveGrace));
  }

  /// YouTube id of the event's stream, or null when it has none.
  static String? videoIdOf(GroupEvent event) {
    final link = event.liveYoutubeLink;
    if (link == null) return null;
    return YoutubePlayer.convertUrlToId(link.url.trim());
  }
}
