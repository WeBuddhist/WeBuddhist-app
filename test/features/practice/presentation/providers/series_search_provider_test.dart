import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/load_error_kind.dart';
import 'package:flutter_pecha/features/home/data/datasource/series_remote_datasource.dart';
import 'package:flutter_pecha/features/home/data/models/series_model.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/series_search_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class _Series implements SeriesRemoteDatasource {
  _Series(this.error);

  final Object? error;

  @override
  Future<List<SeriesModel>> fetchSeries({
    required SeriesQueryParams params,
  }) async {
    if (error != null) throw error!;
    return const [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Searches for "refuge", past the typing delay, and waits for the answer.
Future<SeriesSearchState> _search(Object? error) async {
  final notifier = SeriesSearchNotifier(
    datasource: _Series(error),
    languageCode: 'en',
    includePrivateJoined: false,
  );
  addTearDown(notifier.dispose);
  notifier.search('refuge');
  notifier.retry();
  await Future<void>.delayed(Duration.zero);
  return notifier.state;
}

DioException _dio(DioExceptionType type, {int? status, Object? error}) {
  final request = RequestOptions(path: '/series');
  return DioException(
    requestOptions: request,
    type: type,
    error: error,
    response:
        status == null
            ? null
            : Response(requestOptions: request, statusCode: status),
  );
}

void main() {
  test('a failed search keeps why it failed', () async {
    final server = await _search(
      _dio(
        DioExceptionType.badResponse,
        status: 500,
        error: const ServerException('Server error (500)'),
      ),
    );
    expect(server.error, isNotNull);
    expect(server.errorKind, LoadErrorKind.server);

    final offline = await _search(
      _dio(
        DioExceptionType.connectionError,
        error: const NetworkException('No internet connection'),
      ),
    );
    expect(offline.errorKind, LoadErrorKind.connection);
  });

  test('a search that works has no error', () async {
    final state = await _search(null);

    expect(state.error, isNull);
    expect(state.errorKind, isNull);
    expect(state.isLoading, isFalse);
  });
}
