import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/env.dart';
import 'package:flutter_pecha/features/group_chat/data/datasource/speech_to_text_remote_datasource.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Null when no speech-to-text worker is configured; the prayer request
/// screens then hide the mic and offer typing only.
final speechToTextDatasourceProvider = Provider<SpeechToTextRemoteDatasource?>((
  ref,
) {
  final baseUrl = Env.sttApiUrl;
  if (baseUrl == null) return null;
  // A plain client: the app's Dio has our backend's base URL, cache and
  // retries. The datasource adds the backend access token itself.
  return SpeechToTextRemoteDatasource(
    dio: Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 45),
      ),
    ),
    baseUrl: baseUrl,
    tokenProvider: ref.watch(authTokenProvider),
  );
});
