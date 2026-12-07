import 'package:flutter_pecha/core/constants/app_config.dart';
import 'package:flutter_pecha/core/utils/get_language.dart';
import 'package:flutter_pecha/features/connect/presentation/utils/connect_post_link_utils.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';

abstract final class GroupEventLiveUtils {
  /// The app's own stream languages, in menu order. A stream in any other
  /// language is listed after them.
  static const List<String> languages = [
    AppConfig.englishLanguageCode,
    AppConfig.tibetanLanguageCode,
    AppConfig.chineseLanguageCode,
  ];

  /// The language the viewer wants the stream in until they pick another:
  /// the content language. [pickLanguage] settles on one the event has.
  static String initialLanguage(String contentLanguage) {
    final code = contentLanguage.trim().toLowerCase();
    return code.isEmpty ? AppConfig.englishLanguageCode : code;
  }

  /// Languages the event streams in: those of its playable YouTube links,
  /// each once, lower-case. [languages] come first in their order, then the
  /// rest in link order.
  static List<String> streamLanguages(GroupEvent event) {
    final links =
        event.youtube.where((link) => _videoIdOfLink(link) != null).toList()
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

  /// The language to stream in for a viewer who wants [preferred]: that one
  /// when the event has it, or while its languages are not known. Otherwise
  /// another variant of it ('zh' for 'zh-hans'), then English, then the first
  /// language the event has.
  static String pickLanguage(List<String> available, String preferred) {
    if (available.isEmpty || available.contains(preferred)) return preferred;
    final base = _baseOf(preferred);
    for (final code in available) {
      if (_baseOf(code) == base) return code;
    }
    if (available.contains(AppConfig.englishLanguageCode)) {
      return AppConfig.englishLanguageCode;
    }
    return available.first;
  }

  static String _baseOf(String code) => code.split('-').first;

  /// The language's name in its own script, else the code: the same in the
  /// pill and the menu, so Hindi reads हिन्दी in both.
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

  /// The event's stream link: the last one, in display order, that the
  /// player can open. A channel page or a malformed link is passed over.
  ///
  /// A language streams one session at a time, and a multi-day event gets
  /// a new link for each session, added after the earlier ones: the newest
  /// is the one streaming, the older ones are its recordings. (Fetched in
  /// one language, the event carries that language's links only.)
  static GroupEventLink? streamLinkOf(GroupEvent event) {
    final playable = event.youtube.where((link) => _videoIdOfLink(link) != null);
    if (playable.isEmpty) return null;
    // Ties keep the later one in the list, also the newer one.
    return playable.reduce((a, b) => b.displayOrder >= a.displayOrder ? b : a);
  }

  /// Languages whose stream is live at [now], from [event] as fetched in
  /// every language: those whose newest link is labelled live. None once
  /// the event is over, when the labels may still say live.
  static Set<String> liveLanguages(GroupEvent event, DateTime now) {
    if (hasEnded(event, now)) return const {};
    return _liveLabeledLanguages(event);
  }

  /// The language menu's live dots: [liveLanguages], and those of
  /// [seenLive] (streams that played live on this visit, which can run past
  /// the event's end) whose newest link still says live. A language whose
  /// newest link is a recording gets none, even while it plays. Without the
  /// [event] yet, [seenLive] as they are.
  static Set<String> menuLiveLanguages(
    GroupEvent? event,
    DateTime now,
    Iterable<String> seenLive,
  ) {
    if (event == null) return seenLive.toSet();
    final labeled = _liveLabeledLanguages(event);
    return {
      for (final code in seenLive)
        if (labeled.contains(code.trim().toLowerCase())) code,
      ...liveLanguages(event, now),
    };
  }

  /// Languages whose newest playable link is labelled live, the event's
  /// dates aside.
  static Set<String> _liveLabeledLanguages(GroupEvent event) {
    final newest = <String, GroupEventLink>{};
    for (final link in event.youtube) {
      final code = link.language?.trim().toLowerCase() ?? '';
      if (code.isEmpty || _videoIdOfLink(link) == null) continue;
      final current = newest[code];
      if (current == null || link.displayOrder >= current.displayOrder) {
        newest[code] = link;
      }
    }
    return {
      for (final MapEntry(key: code, value: link) in newest.entries)
        if (isLiveLabel(link.label)) code,
    };
  }

  /// YouTube id of the event's stream, or null when it has none.
  static String? videoIdOf(GroupEvent event) {
    final link = streamLinkOf(event);
    return link == null ? null : _videoIdOfLink(link);
  }

  /// Also reads the `/live/` links the player's own parser does not.
  static String? _videoIdOfLink(GroupEventLink link) =>
      ConnectPostLinkUtils.youtubeVideoId(link.url);
}
