import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/calendar/data/models/calendar_day_model.dart';
import 'package:flutter_pecha/features/calendar/data/models/calendar_month_model.dart';
import 'package:flutter_pecha/features/calendar/data/models/personal_astrology_model.dart';
import 'package:flutter_pecha/features/calendar/data/models/personal_calendar_models.dart'
    show formatApiDate;
import 'package:flutter_pecha/features/calendar/domain/entities/personal_astrology.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_space.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_type.dart';

class CalendarRemoteDatasource {
  final Dio dio;
  final _logger = AppLogger('CalendarRemoteDatasource');

  CalendarRemoteDatasource({required this.dio});

  /// Endpoint: GET /calendar/{year}/{month}?calendar_type=
  ///
  /// [year]/[month] are the Gregorian year and month (1–12). Returns every day
  /// of that Gregorian month, each carrying its lunar data in [calendarType]
  /// (omitted lunar days appear with a null gregorian_date).
  Future<CalendarMonthModel> fetchMonth(
    int year,
    int month, {
    String calendarType = defaultCalendarType,
  }) async {
    return CalendarMonthModel.fromJson(
      await fetchMonthJson(year, month, calendarType: calendarType),
    );
  }

  /// Raw month as served, so the screen cache stores exactly what the API sent.
  /// With [spaceId], the space's own calendar (its observances merged from the
  /// calendars it publishes) instead of [calendarType].
  Future<Map<String, dynamic>> fetchMonthJson(
    int year,
    int month, {
    String calendarType = defaultCalendarType,
    String? spaceId,
  }) async {
    try {
      final response = await dio.get(
        '/calendar/$year/$month',
        queryParameters:
            spaceId != null
                ? {'space_id': spaceId}
                : {'calendar_type': calendarType},
        options: Options(extra: {'no_cache': true}),
      );
      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      }
      _logger.error('Failed to load calendar month: ${response.statusCode}');
      throw _statusToException(response.statusCode, 'Failed to load calendar');
    } on DioException catch (e) {
      _logger.error('Dio error in fetchMonth', e);
      throw _dioToException(e, 'Failed to load calendar');
    }
  }

  /// Endpoint: GET /calendar/today?calendar_type=
  Future<CalendarDayModel> fetchToday({
    String calendarType = defaultCalendarType,
  }) async {
    return CalendarDayModel.fromJson(
      await fetchTodayJson(calendarType: calendarType),
    );
  }

  Future<Map<String, dynamic>> fetchTodayJson({
    String calendarType = defaultCalendarType,
  }) async {
    try {
      final response = await dio.get(
        '/calendar/today',
        queryParameters: {'calendar_type': calendarType},
        options: Options(extra: {'no_cache': true}),
      );
      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        return data['day'] as Map<String, dynamic>;
      }
      _logger.error('Failed to load today: ${response.statusCode}');
      throw _statusToException(response.statusCode, 'Failed to load today');
    } on DioException catch (e) {
      _logger.error('Dio error in fetchToday', e);
      throw _dioToException(e, 'Failed to load today');
    }
  }

  /// Endpoint: GET /calendar/types
  ///
  /// Every calendar the backend lists, grouped by tradition.
  Future<List<CalendarTradition>> fetchTypes() async {
    try {
      final response = await dio.get('/calendar/types');
      if (response.statusCode == 200) {
        return CalendarTradition.listFromJson(response.data);
      }
      _logger.error('Failed to load calendar types: ${response.statusCode}');
      throw _statusToException(
        response.statusCode,
        'Failed to load calendar types',
      );
    } on DioException catch (e) {
      _logger.error('Dio error in fetchTypes', e);
      throw _dioToException(e, 'Failed to load calendar types');
    }
  }

  /// Endpoint: GET /calendar/about-me
  ///
  /// Personal astrology for [birthDate] on [date]. Tibetan calendars only.
  Future<PersonalAstrology> fetchPersonalAstrology({
    required DateTime birthDate,
    required DateTime date,
    String calendarType = astrologyCalendarType,
  }) async {
    try {
      final response = await dio.get(
        '/calendar/about-me',
        queryParameters: {
          'birth_date': formatApiDate(birthDate),
          'date': formatApiDate(date),
          'calendar_type': calendarType,
        },
      );
      if (response.statusCode == 200) {
        return personalAstrologyFromJson(
          Map<String, dynamic>.from(response.data as Map),
        );
      }
      throw _statusToException(response.statusCode, 'Failed to load astrology');
    } on DioException catch (e) {
      _logger.error('Dio error in fetchPersonalAstrology', e);
      throw _dioToException(e, 'Failed to load astrology');
    }
  }

  /// Endpoint: GET /users/me/calendar/spaces
  ///
  /// Joined spaces that publish a calendar, for the "From your groups" list.
  Future<List<CalendarSpace>> fetchCalendarSpaces({
    required String language,
  }) async {
    try {
      final response = await dio.get(
        '/users/me/calendar/spaces',
        queryParameters: {'language': language},
        options: Options(extra: {'no_cache': true}),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        final rows = data is Map ? data['spaces'] : null;
        return [
          for (final row in rows is List ? rows : const [])
            if (CalendarSpace.fromSpacesRow(row, language) case final space?)
              space,
        ];
      }
      throw _statusToException(
        response.statusCode,
        'Failed to load calendar spaces',
      );
    } on DioException catch (e) {
      _logger.error('Dio error in fetchCalendarSpaces', e);
      throw _dioToException(e, 'Failed to load calendar spaces');
    }
  }

  AppException _statusToException(int? status, String message) {
    return switch (status) {
      401 => AuthenticationException(message),
      403 => AuthorizationException(message),
      404 => NotFoundException(message),
      _ => ServerException(message),
    };
  }

  AppException _dioToException(DioException e, String message) {
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return NetworkException(message);
    }
    final status = e.response?.statusCode;
    if (status != null) return _statusToException(status, message);
    return ServerException(message);
  }
}
