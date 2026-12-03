import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/core/widgets/cached_network_image_widget.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_pecha/features/practice/data/models/space_chant_book_admin_models.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/space_chant_book_admin_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_book_colors.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_text.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/upload_recording_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

/// Saves a chant's recordings, in order (the first is its default voice);
/// resolves to the failure, or null once saved.
typedef SaveChantAudio = Future<Failure?> Function(List<String> assetIds);

/// The Audio sheet for a chant of [spaceId]'s book: the space's recordings,
/// ticked when the chant offers them. Each tick saves at once through
/// [onSave]; the first ticked is the default voice, which Default voice
/// changes. [offered] is what the chant offers now.
Future<void> showChantAudioSheet(
  BuildContext context, {
  required String chantTitle,
  required String spaceId,
  required String? spaceName,
  required List<MyRecitationCollectionItemAudioModel> offered,
  required SaveChantAudio onSave,
  String? fallbackImageUrl,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder:
        (_) => ChantAudioSheet(
          chantTitle: chantTitle,
          spaceId: spaceId,
          spaceName: spaceName,
          offered: offered,
          onSave: onSave,
          fallbackImageUrl: fallbackImageUrl,
        ),
  );
}

/// One change to a chant's offered recordings: the list as it stands in,
/// the list wanted out. Returning the same list means nothing to save.
typedef _OfferedChange = List<String> Function(List<String> offered);

/// Offers [id] last, unless it is offered already.
_OfferedChange _offer(String id) =>
    (offered) => offered.contains(id) ? offered : [...offered, id];

/// Stops offering [id].
_OfferedChange _withdraw(String id) =>
    (offered) =>
        offered.contains(id)
            ? [
              for (final other in offered)
                if (other != id) other,
            ]
            : offered;

/// Offers [id] first, as the default voice, whether or not it is offered.
_OfferedChange _makeFirst(String id) =>
    (offered) =>
        offered.isNotEmpty && offered.first == id
            ? offered
            : [
              id,
              for (final other in offered)
                if (other != id) other,
            ];

class ChantAudioSheet extends ConsumerStatefulWidget {
  const ChantAudioSheet({
    super.key,
    required this.chantTitle,
    required this.spaceId,
    required this.spaceName,
    required this.offered,
    required this.onSave,
    this.fallbackImageUrl,
  });

  final String chantTitle;
  final String spaceId;
  final String? spaceName;
  final List<MyRecitationCollectionItemAudioModel> offered;
  final SaveChantAudio onSave;
  final String? fallbackImageUrl;

  /// The most recordings a space chant offers (the API refuses more).
  static const int maxOffered =
      SetChantBookItemAudioRequest.maxRecordingsPerChant;

  @override
  ConsumerState<ChantAudioSheet> createState() => _ChantAudioSheetState();
}

class _ChantAudioSheetState extends ConsumerState<ChantAudioSheet> {
  /// The offered recordings' ids, default first.
  late List<String> _offered = [for (final a in widget.offered) a.id];

  /// Titles of offered recordings, kept for those the library lacks (or
  /// doesn't list yet).
  late final Map<String, String> _offeredTitles = {
    for (final a in widget.offered) a.id: (a.reciterName ?? a.title).trim(),
  };

  bool _saving = false;
  bool _choosingDefault = false;
  final _preview = RecordingPreviewPlayer();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _preview.addListener(_onPreviewChanged);
  }

  @override
  void dispose() {
    _preview.removeListener(_onPreviewChanged);
    _preview.dispose();
    super.dispose();
  }

  void _onPreviewChanged() {
    if (mounted) setState(() {});
  }

  String _titleOf(String id, Map<String, SpaceAudioAssetModel> library) {
    final asset = library[id];
    if (asset != null) return (asset.reciterName ?? asset.title).trim();
    return _offeredTitles[id] ?? '';
  }

  void _toast(String message, {SnackBarAction? action}) {
    final messenger = _messengerKey.currentState;
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(SnackBar(content: Text(message), action: action));
  }

  /// Makes [change] to the offered list and saves the result, shown at once
  /// and put back if the save fails. Returns whether the list now holds
  /// the change.
  ///
  /// [change] is given the list as it is when it runs, never a copy taken
  /// earlier: Retry and Undo run it again later, after other ticks may
  /// have saved, and must not put an old list back over them.
  Future<bool> _apply(_OfferedChange change) async {
    if (_saving) return false;
    final previous = _offered;
    final next = change(previous);
    if (listEquals(next, previous)) return true;
    if (next.length > ChantAudioSheet.maxOffered) {
      _toast(context.l10n.chant_book_audio_limit(ChantAudioSheet.maxOffered));
      return false;
    }
    setState(() {
      _offered = next;
      _saving = true;
    });
    final failure = await widget.onSave(next);
    if (!mounted) return false;
    setState(() {
      _saving = false;
      if (failure != null) _offered = previous;
    });
    if (failure != null) {
      final l10n = context.l10n;
      _toast(
        l10n.chant_book_save_failed,
        action: SnackBarAction(
          label: l10n.retry,
          onPressed: () => _apply(change),
        ),
      );
      return false;
    }
    return true;
  }

  Future<void> _toggle(
    SpaceAudioAssetModel asset,
    Map<String, SpaceAudioAssetModel> library,
  ) async {
    final id = asset.id;
    if (!_offered.contains(id)) {
      await _apply(_offer(id));
      return;
    }
    final wasDefault = _offered.first == id;
    if (!await _apply(_withdraw(id)) || !mounted) return;
    if (wasDefault && _offered.isNotEmpty) {
      final l10n = context.l10n;
      _toast(
        l10n.chant_book_now_default(_titleOf(_offered.first, library)),
        action: SnackBarAction(
          label: l10n.undo,
          // Back as the default voice, in the list as it is by then.
          onPressed: () => _apply(_makeFirst(id)),
        ),
      );
    }
  }

  /// Upload audio: a recording added to the space, then offered here.
  Future<void> _uploadAndOffer() async {
    if (_saving) return;
    // Said before the upload, not after it: a full chant can't offer it.
    if (_offered.length >= ChantAudioSheet.maxOffered) {
      _toast(context.l10n.chant_book_audio_limit(ChantAudioSheet.maxOffered));
      return;
    }
    await _preview.stop();
    if (!mounted) return;
    final uploaded = await pickAndUploadRecording(
      context,
      destinations: [
        RecordingDestination(
          spaceId: widget.spaceId,
          name: widget.spaceName ?? '',
        ),
      ],
      messenger: _messengerKey.currentState,
    );
    if (uploaded == null || !mounted) return;
    _offeredTitles[uploaded.asset.id] = uploaded.asset.title;
    await _apply(_offer(uploaded.asset.id));
  }

  Future<void> _makeDefault(String id) async {
    final saved = await _apply(_makeFirst(id));
    if (saved && mounted) setState(() => _choosingDefault = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final titleColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final secondary = ChantBookColors.secondaryText(isDark);
    final libraryAsync = ref.watch(spaceAudioLibraryProvider(widget.spaceId));
    final assets =
        libraryAsync.valueOrNull?.fold((_) => null, (list) => list) ??
        const <SpaceAudioAssetModel>[];
    final library = {for (final a in assets) a.id: a};

    final Widget body;
    if (_choosingDefault) {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _ChantHeading(title: widget.chantTitle, color: titleColor),
          const SizedBox(height: 8),
          for (final id in _offered)
            _RecordingRow(
              title: _titleOf(id, library),
              imageUrl: library[id]?.imageUrl ?? widget.fallbackImageUrl,
              isDefault: false,
              isPlaying: _preview.playingId == id,
              onPreview:
                  library[id]?.url == null
                      ? null
                      : () => _preview.toggle(id, library[id]!.url!),
              trailing: _TickMark(
                ticked: id == _offered.first,
                isDark: isDark,
                onTap: _saving ? null : () => _makeDefault(id),
              ),
              isDark: isDark,
            ),
        ],
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _ChantHeading(title: widget.chantTitle, color: titleColor),
          if (_offered.isNotEmpty) ...[
            const SizedBox(height: 10),
            _DefaultVoiceRow(
              label: l10n.chant_book_default_voice,
              value: _titleOf(_offered.first, library),
              isDark: isDark,
              onTap:
                  _saving
                      ? null
                      : () => setState(() => _choosingDefault = true),
            ),
          ],
          const SizedBox(height: 16),
          if (widget.spaceName case final name?)
            Text(name, style: TextStyle(fontSize: 13, color: secondary)),
          ...libraryAsync.when(
            data:
                (either) => either.fold(
                  (_) => [
                    _LoadError(
                      isDark: isDark,
                      onRetry:
                          () => ref.invalidate(
                            spaceAudioLibraryProvider(widget.spaceId),
                          ),
                    ),
                  ],
                  (list) => [
                    if (list.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          l10n.chant_book_no_recordings,
                          style: TextStyle(fontSize: 14, color: secondary),
                        ),
                      ),
                    for (final asset in list)
                      _RecordingRow(
                        title: (asset.reciterName ?? asset.title).trim(),
                        imageUrl: asset.imageUrl ?? widget.fallbackImageUrl,
                        isDefault:
                            _offered.isNotEmpty && _offered.first == asset.id,
                        isPlaying: _preview.playingId == asset.id,
                        onPreview:
                            asset.url == null
                                ? null
                                : () => _preview.toggle(asset.id, asset.url!),
                        trailing: _TickMark(
                          ticked: _offered.contains(asset.id),
                          isDark: isDark,
                          onTap: _saving ? null : () => _toggle(asset, library),
                        ),
                        isDark: isDark,
                      ),
                    _UploadRow(
                      label: l10n.chant_book_upload_audio,
                      isDark: isDark,
                      onTap: _saving ? null : _uploadAndOffer,
                    ),
                  ],
                ),
            loading:
                () => const [
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
            error:
                (_, _) => [
                  _LoadError(
                    isDark: isDark,
                    onRetry:
                        () => ref.invalidate(
                          spaceAudioLibraryProvider(widget.spaceId),
                        ),
                  ),
                ],
          ),
        ],
      );
    }

    final height = MediaQuery.sizeOf(context).height * 0.75;
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: ScaffoldMessenger(
          key: _messengerKey,
          child: Scaffold(
            backgroundColor: ChantBookColors.sheet(isDark),
            body: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SheetTitleBar(
                    title:
                        _choosingDefault
                            ? l10n.chant_book_choose_default
                            : l10n.chant_book_audio,
                    isDark: isDark,
                    titleColor: titleColor,
                    onBack:
                        _choosingDefault
                            ? () => setState(() => _choosingDefault = false)
                            : null,
                  ),
                  SizedBox(
                    height: 2,
                    child: _saving ? const LinearProgressIndicator() : null,
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Plays one recording at a time, from the start, and says which: a
/// remote one by its URL, or a picked file by its path ([isFile]).
class RecordingPreviewPlayer extends ChangeNotifier {
  RecordingPreviewPlayer({AudioPlayer Function()? createPlayer})
    : _createPlayer = createPlayer ?? AudioPlayer.new;

  static final _logger = AppLogger('ChantAudioPreview');

  /// Builds the player; tests pass a fake since just_audio needs a platform.
  final AudioPlayer Function() _createPlayer;

  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _state;
  String? playingId;
  bool _disposed = false;

  /// Moves on with every [stop], so a [toggle] still letting the last player
  /// go knows a newer tap (or a stop) has replaced it.
  int _generation = 0;

  /// Done once every player let go so far is silent. Each [stop] waits for
  /// it, so a tap never starts over a recording an earlier tap is stopping.
  Future<void> _released = Future.value();

  Future<void> toggle(String id, String source, {bool isFile = false}) async {
    if (_disposed) return;
    if (playingId == id) return stop();
    final stopping = stop();
    final generation = _generation;
    await stopping;
    if (_disposed || generation != _generation) return;
    final player = _createPlayer();
    _player = player;
    playingId = id;
    notifyListeners();
    _state = player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) stop();
    });
    try {
      if (isFile) {
        await player.setFilePath(source);
      } else {
        await player.setUrl(source);
      }
      if (_player != player) return;
      unawaited(
        player.play().catchError((Object e) {
          _logger.warning('Failed to play a recording: $e');
        }),
      );
    } catch (e) {
      _logger.warning('Failed to load a recording: $e');
      if (_player == player) await stop();
    }
  }

  /// Stops what is playing. Who is playing is cleared at once, before any
  /// wait, so nothing is announced once this is disposed.
  Future<void> stop() {
    _generation++;
    final player = _player;
    final state = _state;
    _player = null;
    _state = null;
    if (playingId != null) {
      playingId = null;
      if (!_disposed) notifyListeners();
    }
    if (player == null) return _released;
    return _released = Future.wait([_released, _release(player, state)]);
  }

  static Future<void> _release(
    AudioPlayer player,
    StreamSubscription<PlayerState>? state,
  ) async {
    try {
      await state?.cancel();
      await player.stop();
      await player.dispose();
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    // Clears who is playing now; the player itself is let go after.
    unawaited(stop());
    super.dispose();
  }
}

class _SheetTitleBar extends StatelessWidget {
  const _SheetTitleBar({
    required this.title,
    required this.isDark,
    required this.titleColor,
    this.onBack,
  });

  final String title;
  final bool isDark;
  final Color titleColor;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ChantBookColors.tint(isDark),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: titleColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(onBack == null ? 20 : 4, 4, 8, 4),
            child: Row(
              children: [
                if (onBack != null)
                  IconButton(
                    tooltip: context.l10n.back,
                    icon: Icon(AppAssets.arrowLeft, color: titleColor),
                    onPressed: onBack,
                  ),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                ),
                if (onBack == null)
                  IconButton(
                    tooltip: context.l10n.close,
                    icon: Icon(AppAssets.x, color: titleColor),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChantHeading extends StatelessWidget {
  const _ChantHeading({required this.title, required this.color});

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ChantContentText(
      title,
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color),
    );
  }
}

/// "Default voice" and the default's name, opening Choose default.
class _DefaultVoiceRow extends StatelessWidget {
  const _DefaultVoiceRow({
    required this.label,
    required this.value,
    required this.isDark,
    this.onTap,
  });

  final String label;
  final String value;
  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final titleColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    return Material(
      color: isDark ? AppColors.surfaceDark : AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Text(label, style: TextStyle(fontSize: 15, color: titleColor)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: ChantBookColors.secondaryText(isDark),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                AppAssets.caretRight,
                size: 14,
                color: ChantBookColors.secondaryText(isDark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One recording: its picture, its name (with Default when it is), a play
/// button for a preview, then [trailing].
class _RecordingRow extends StatelessWidget {
  const _RecordingRow({
    required this.title,
    required this.imageUrl,
    required this.isDefault,
    required this.isPlaying,
    required this.onPreview,
    required this.trailing,
    required this.isDark,
  });

  final String title;
  final String? imageUrl;
  final bool isDefault;
  final bool isPlaying;
  final VoidCallback? onPreview;
  final Widget trailing;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titleColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CachedNetworkImageWidget(
            imageUrl: imageUrl,
            fallbackAsset: AppAssets.myCollectionDefault,
            width: 44,
            height: 44,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isDefault)
                  Container(
                    margin: const EdgeInsets.only(bottom: 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: ChantBookColors.tint(isDark),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      l10n.chant_book_default_badge,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                      ),
                    ),
                  ),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: titleColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ChantCircleButton(
            icon: isPlaying ? AppAssets.pause : AppAssets.play,
            iconSize: 16,
            semanticLabel: isPlaying ? l10n.player_pause : l10n.player_play,
            onPressed: onPreview,
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}

/// A filled tick when offered, an outlined + when not.
class _TickMark extends StatelessWidget {
  const _TickMark({required this.ticked, required this.isDark, this.onTap});

  final bool ticked;
  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    return Semantics(
      checked: ticked,
      button: true,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: SizedBox.square(
          dimension: 40,
          child: Center(
            child:
                ticked
                    ? Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        AppAssets.check,
                        size: 14,
                        color:
                            isDark
                                ? AppColors.textPrimary
                                : AppColors.surfaceWhite,
                      ),
                    )
                    : Icon(
                      AppAssets.plusCircle,
                      size: 28,
                      color: ChantBookColors.secondaryText(isDark),
                    ),
          ),
        ),
      ),
    );
  }
}

/// "Upload audio", under the space's recordings.
class _UploadRow extends StatelessWidget {
  const _UploadRow({required this.label, required this.isDark, this.onTap});

  final String label;
  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final titleColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: ChantBookColors.tint(isDark),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(AppAssets.plus, size: 20, color: titleColor),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: titleColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.isDark, required this.onRetry});

  final bool isDark;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.somethingWrong,
            style: TextStyle(
              fontSize: 13,
              color: ChantBookColors.secondaryText(isDark),
            ),
          ),
        ),
        TextButton(onPressed: onRetry, child: Text(l10n.retry)),
      ],
    );
  }
}
