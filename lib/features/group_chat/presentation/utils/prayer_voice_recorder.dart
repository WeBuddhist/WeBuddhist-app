import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/group_chat/data/datasource/speech_to_text_remote_datasource.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

enum PrayerVoiceStatus { idle, recording, transcribing }

/// What a mic tap led to.
enum PrayerVoiceStart { started, denied, failed }

/// Records a spoken prayer request and turns it into text through the
/// speech-to-text worker. One recording at a time; the recording is deleted
/// once it has been sent or discarded.
class PrayerVoiceRecorder extends ChangeNotifier {
  PrayerVoiceRecorder({required this.datasource, AudioRecorder? recorder})
    : _recorderOrNull = recorder;

  final SpeechToTextRemoteDatasource datasource;
  // Made on the first mic tap: opening the sheet to type touches no audio.
  AudioRecorder? _recorderOrNull;
  AudioRecorder get _recorder => _recorderOrNull ??= AudioRecorder();
  final _logger = AppLogger('PrayerVoiceRecorder');

  /// The worker refuses longer recordings.
  static const Duration maxDuration = Duration(seconds: 60);

  /// When the timer turns into a countdown.
  static const Duration countdownFrom = Duration(seconds: 10);

  /// Bars in the waveform, as in the design.
  static const int levelCount = 19;

  static const _levelInterval = Duration(milliseconds: 90);

  // AAC mono at a speech bitrate keeps a full minute near 250 KB, far under
  // the worker's 2 MB cap.
  static const _config = RecordConfig(
    encoder: AudioEncoder.aacLc,
    bitRate: 32000,
    sampleRate: 16000,
    numChannels: 1,
  );

  PrayerVoiceStatus _status = PrayerVoiceStatus.idle;
  PrayerVoiceStatus get status => _status;

  /// Also true while a start is waiting on permission or the recorder, so a
  /// second tap can't begin another.
  bool get isBusy => _status != PrayerVoiceStatus.idle || _starting;
  bool _starting = false;

  Duration _elapsed = Duration.zero;
  Duration get elapsed => _elapsed;

  Duration get remaining => maxDuration - _elapsed;

  /// Recent input levels, oldest first, each 0 to 1.
  List<double> get levels => List.unmodifiable(_levels);
  final List<double> _levels = List.filled(levelCount, 0, growable: true);

  /// Whether the user has refused the microphone once; the mic then points
  /// to Settings.
  bool get permissionDenied => _permissionDenied;
  bool _permissionDenied = false;

  /// Called when a recording reaches [maxDuration] and stops by itself, so
  /// the screen can transcribe it as if the user had tapped done.
  VoidCallback? onLimitReached;

  String? _path;
  Timer? _ticker;
  StreamSubscription<Amplitude>? _amplitude;
  DateTime? _startedAt;
  bool _disposed = false;

  Future<PrayerVoiceStart> start() async {
    if (isBusy) return PrayerVoiceStart.failed;
    _starting = true;
    _notify();
    try {
      if (!await _recorder.hasPermission()) {
        _permissionDenied = true;
        _notify();
        return PrayerVoiceStart.denied;
      }
      _permissionDenied = false;
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/prayer_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(_config, path: path);
      if (_disposed) {
        await _recorder.cancel();
        return PrayerVoiceStart.failed;
      }
      _path = path;
      _startedAt = DateTime.now();
      _elapsed = Duration.zero;
      _levels.fillRange(0, _levels.length, 0);
      _status = PrayerVoiceStatus.recording;
      _amplitude = _recorder
          .onAmplitudeChanged(_levelInterval)
          .listen(_onAmplitude);
      _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
        _tick();
      });
      _notify();
      return PrayerVoiceStart.started;
    } catch (e, st) {
      _logger.error('Could not start recording', e, st);
      await _reset();
      return PrayerVoiceStart.failed;
    } finally {
      _starting = false;
      _notify();
    }
  }

  /// Stops the recording and returns what was said: empty when nothing was
  /// heard. Throws [SpeechToTextException] when the worker gives no text.
  Future<String> finish({String? language}) async {
    if (_status != PrayerVoiceStatus.recording) return '';
    _stopListening();
    _status = PrayerVoiceStatus.transcribing;
    _notify();
    String? path;
    try {
      path = await _recorder.stop() ?? _path;
      if (path == null) throw const SpeechToTextException();
      return await datasource.transcribe(path, language: language);
    } finally {
      _deleteFile(path ?? _path);
      _path = null;
      _status = PrayerVoiceStatus.idle;
      _notify();
    }
  }

  /// Discards the recording.
  Future<void> cancel() async {
    if (_status != PrayerVoiceStatus.recording) return;
    await _reset();
  }

  void _onAmplitude(Amplitude amplitude) {
    // dBFS: about -50 is a quiet room, 0 is as loud as the mic goes.
    final level = ((amplitude.current + 50) / 50).clamp(0.0, 1.0);
    _levels
      ..removeAt(0)
      ..add(level.isNaN ? 0 : level);
    _notify();
  }

  void _tick() {
    final startedAt = _startedAt;
    if (startedAt == null) return;
    _elapsed = DateTime.now().difference(startedAt);
    if (_elapsed >= maxDuration) {
      _elapsed = maxDuration;
      _stopListening();
      onLimitReached?.call();
    }
    _notify();
  }

  void _stopListening() {
    _ticker?.cancel();
    _ticker = null;
    unawaited(_amplitude?.cancel());
    _amplitude = null;
  }

  Future<void> _reset() async {
    _stopListening();
    try {
      // Cancel also deletes the file.
      await _recorder.cancel();
    } catch (e) {
      _logger.warning('Could not cancel recording', e);
    }
    _deleteFile(_path);
    _path = null;
    _elapsed = Duration.zero;
    _status = PrayerVoiceStatus.idle;
    _notify();
  }

  void _deleteFile(String? path) {
    if (path != null) unawaited(_deleteFileAt(path));
  }

  Future<void> _deleteFileAt(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (e) {
      _logger.warning('Could not delete recording', e);
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopListening();
    final path = _path;
    final recorder = _recorderOrNull;
    if (recorder != null) {
      unawaited(
        recorder
            .cancel()
            .catchError((Object _) {})
            .whenComplete(recorder.dispose),
      );
    }
    _deleteFile(path);
    super.dispose();
  }
}
