import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/practice/data/datasource/space_chant_book_admin_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/models/space_chant_book_admin_models.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/space_chant_book_admin_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_audio_sheet.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_book_colors.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

/// A space a recording can be uploaded to.
class RecordingDestination {
  const RecordingDestination({required this.spaceId, required this.name});

  final String spaceId;
  final String name;
}

/// A recording now in a space's library.
class UploadedRecording {
  const UploadedRecording({required this.asset, required this.destination});

  final SpaceAudioAssetModel asset;
  final RecordingDestination destination;
}

/// Picks an audio file, then shows Upload audio for it: its name (the file
/// name to start with), a preview, and, with more than one of
/// [destinations], which space it goes to. Done uploads it. Resolves to
/// the recording once uploaded, or null when the user backs out. A file
/// the server would refuse (type, size) is refused here, with a message.
///
/// [messenger] says why a file was refused; by default the one above
/// [context].
Future<UploadedRecording?> pickAndUploadRecording(
  BuildContext context, {
  required List<RecordingDestination> destinations,
  String? chantTitle,
  ScaffoldMessengerState? messenger,
}) async {
  if (destinations.isEmpty) return null;
  messenger ??= ScaffoldMessenger.of(context);
  final l10n = context.l10n;

  final FilePickerResult? picked;
  try {
    picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions:
          SpaceChantBookAdminRemoteDatasource.audioExtensions.toList(),
    );
  } catch (e) {
    AppLogger('UploadRecording').warning('Could not open the file picker: $e');
    messenger.showSnackBar(SnackBar(content: Text(l10n.something_went_wrong)));
    return null;
  }
  final file = picked?.files.singleOrNull;
  final path = file?.path;
  if (file == null || path == null || !context.mounted) return null;

  final extension = file.name.split('.').last.toLowerCase();
  if (!SpaceChantBookAdminRemoteDatasource.audioExtensions.contains(
    extension,
  )) {
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.chant_book_upload_wrong_type)),
    );
    return null;
  }
  if (file.size > SpaceChantBookAdminRemoteDatasource.maxAudioBytes) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          l10n.chant_book_upload_too_large(
            SpaceChantBookAdminRemoteDatasource.maxAudioBytes ~/ (1024 * 1024),
          ),
        ),
      ),
    );
    return null;
  }

  return showModalBottomSheet<UploadedRecording>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder:
        (_) => UploadRecordingSheet(
          path: path,
          fileName: file.name,
          sizeBytes: file.size,
          destinations: destinations,
          chantTitle: chantTitle,
        ),
  );
}

class UploadRecordingSheet extends ConsumerStatefulWidget {
  const UploadRecordingSheet({
    super.key,
    required this.path,
    required this.fileName,
    required this.sizeBytes,
    required this.destinations,
    this.chantTitle,
  });

  final String path;
  final String fileName;
  final int sizeBytes;
  final List<RecordingDestination> destinations;
  final String? chantTitle;

  @override
  ConsumerState<UploadRecordingSheet> createState() =>
      _UploadRecordingSheetState();
}

enum _UploadState { ready, uploading, failed }

class _UploadRecordingSheetState extends ConsumerState<UploadRecordingSheet> {
  static final _logger = AppLogger('UploadRecordingSheet');

  late final _name = TextEditingController(
    text: _withoutExtension(widget.fileName),
  );
  final _preview = RecordingPreviewPlayer();
  CancelToken? _cancel;
  _UploadState _state = _UploadState.ready;
  double _progress = 0;
  int _destination = 0;

  /// Measured here: the server stores what it is sent.
  Duration? _duration;

  @override
  void initState() {
    super.initState();
    _name.addListener(_onChanged);
    _preview.addListener(_onChanged);
    _measure();
  }

  @override
  void dispose() {
    _cancel?.cancel();
    _name.dispose();
    _preview.removeListener(_onChanged);
    _preview.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _measure() async {
    final player = AudioPlayer();
    try {
      final duration = await player.setFilePath(widget.path);
      if (mounted) setState(() => _duration = duration);
    } catch (e) {
      _logger.warning('Could not read the recording\'s length: $e');
    } finally {
      try {
        await player.dispose();
      } catch (_) {}
    }
  }

  static String _withoutExtension(String name) {
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  Future<void> _upload() async {
    final title = _name.text.trim();
    if (title.isEmpty || _state == _UploadState.uploading) return;
    final destination = widget.destinations[_destination];
    final cancel = CancelToken();
    setState(() {
      _cancel = cancel;
      _state = _UploadState.uploading;
      _progress = 0;
    });
    await _preview.stop();
    final result = await ref
        .read(spaceChantBookAdminRepositoryProvider)
        .uploadAudio(
          spaceId: destination.spaceId,
          file: File(widget.path),
          title: title,
          durationMs: _duration?.inMilliseconds,
          cancelToken: cancel,
          onSendProgress: (sent, total) {
            if (!mounted || total <= 0) return;
            setState(() => _progress = sent / total);
          },
        );
    if (!mounted || cancel.isCancelled) return;
    result.fold(
      (failure) {
        _logger.error('Failed to upload a recording: ${failure.message}');
        setState(() => _state = _UploadState.failed);
      },
      (asset) {
        ref.invalidate(spaceAudioLibraryProvider(destination.spaceId));
        Navigator.of(
          context,
        ).pop(UploadedRecording(asset: asset, destination: destination));
      },
    );
  }

  void _close() {
    _cancel?.cancel();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final secondary = ChantBookColors.secondaryText(isDark);
    final uploading = _state == _UploadState.uploading;
    final canUpload = !uploading && _name.text.trim().isNotEmpty;
    final playing = _preview.playingId == widget.path;

    final String status;
    final Color statusColor;
    switch (_state) {
      case _UploadState.ready:
        status = _formatSize(widget.sizeBytes);
        statusColor = secondary;
      case _UploadState.uploading:
        status = l10n.chant_book_uploading((_progress * 100).round());
        statusColor = secondary;
      case _UploadState.failed:
        status = l10n.chant_book_upload_failed;
        statusColor = AppColors.error;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: ColoredBox(
          color: ChantBookColors.sheet(isDark),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ColoredBox(
                  color: ChantBookColors.tint(isDark),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 20, 4),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: l10n.back,
                          icon: Icon(AppAssets.arrowLeft, color: titleColor),
                          onPressed: _close,
                        ),
                        Text(
                          l10n.chant_book_upload_audio,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: titleColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    children: [
                      if (widget.chantTitle case final chant?) ...[
                        ChantContentText(
                          chant,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      _FileCard(
                        isDark: isDark,
                        name: _name,
                        enabled: !uploading,
                        status: status,
                        statusColor: statusColor,
                        onStatusTap:
                            _state == _UploadState.failed ? _upload : null,
                        progress: uploading ? _progress : null,
                        playing: playing,
                        duration: _duration,
                        onPreview:
                            () => _preview.toggle(
                              widget.path,
                              widget.path,
                              isFile: true,
                            ),
                        onRemove: _close,
                      ),
                      if (widget.destinations.length > 1) ...[
                        const SizedBox(height: 16),
                        Text(
                          l10n.chant_book_add_to_label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: secondary,
                          ),
                        ),
                        for (var i = 0; i < widget.destinations.length; i++)
                          _DestinationRow(
                            label: widget.destinations[i].name,
                            selected: i == _destination,
                            isDark: isDark,
                            onTap:
                                uploading
                                    ? null
                                    : () => setState(() => _destination = i),
                          ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 50,
                        child: FilledButton(
                          onPressed: canUpload ? _upload : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: titleColor,
                            foregroundColor:
                                isDark
                                    ? AppColors.textPrimary
                                    : AppColors.surfaceWhite,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            l10n.done,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed: _close,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: titleColor,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            l10n.cancel,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _formatSize(int bytes) {
    final mb = bytes / (1024 * 1024);
    if (mb >= 0.1) return '${mb.toStringAsFixed(1)} MB';
    return '${(bytes / 1024).ceil()} KB';
  }
}

/// The picked file: its name (editable), how the upload is going, a
/// preview with its length, and a bin to drop it.
class _FileCard extends StatelessWidget {
  const _FileCard({
    required this.isDark,
    required this.name,
    required this.enabled,
    required this.status,
    required this.statusColor,
    required this.onStatusTap,
    required this.progress,
    required this.playing,
    required this.duration,
    required this.onPreview,
    required this.onRemove,
  });

  final bool isDark;
  final TextEditingController name;
  final bool enabled;
  final String status;
  final Color statusColor;
  final VoidCallback? onStatusTap;
  final double? progress;
  final bool playing;
  final Duration? duration;
  final VoidCallback onPreview;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titleColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final border = isDark ? AppColors.grey800 : AppColors.grey300;
    final length = duration;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: ChantBookColors.tint(isDark),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(AppAssets.fileAudio, color: titleColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: name,
                      enabled: enabled,
                      maxLines: null,
                      textInputAction: TextInputAction.done,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: l10n.chant_book_recording_name_hint,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: titleColor, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: onStatusTap,
                      child: Text(
                        status,
                        style: TextStyle(fontSize: 12, color: statusColor),
                      ),
                    ),
                    if (progress != null) ...[
                      const SizedBox(height: 6),
                      LinearProgressIndicator(value: progress),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.chant_book_remove_file,
                icon: const Icon(AppAssets.trash, color: AppColors.error),
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ChantCircleButton(
                icon: playing ? AppAssets.pause : AppAssets.play,
                iconSize: 16,
                semanticLabel: playing ? l10n.player_pause : l10n.player_play,
                onPressed: onPreview,
              ),
              const Spacer(),
              if (length != null)
                Text(
                  _formatDuration(length),
                  style: TextStyle(
                    fontSize: 13,
                    color: ChantBookColors.secondaryText(isDark),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

class _DestinationRow extends StatelessWidget {
  const _DestinationRow({
    required this.label,
    required this.selected,
    required this.isDark,
    this.onTap,
  });

  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final titleColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isDark ? AppColors.grey800 : AppColors.grey300,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, color: titleColor),
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 22,
                color:
                    selected
                        ? titleColor
                        : ChantBookColors.secondaryText(isDark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
