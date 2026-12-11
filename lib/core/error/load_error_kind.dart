import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/failures.dart';

/// Why something could not be loaded, as the person should be told it.
enum LoadErrorKind {
  /// The phone could not reach the server: "check your connection".
  connection,

  /// The server answered with an error, or the app is set up wrong: the
  /// connection is fine, so it is worth trying again later.
  server,

  /// There is nothing there: "no content".
  missing,

  /// The server refused the session or the app's key (401). Shown as the
  /// service's fault: signing in again is not something that fixes it.
  signedOut,

  /// The person may not see or do this (403).
  forbidden,

  /// Too many requests in a short time (429): "wait a moment".
  rateLimited,
}

/// The [LoadErrorKind] of [error]: a [DioException] (by the domain exception
/// the error interceptor puts in it, else by its own type), an
/// [AppException], a [Failure], or anything else thrown. Only a missing
/// resource, a failed connection, a refused session or permission, or a
/// rate limit says so; every other error is the server's or the setup's,
/// never the person's connection.
LoadErrorKind loadErrorKindOf(Object? error) {
  final inner =
      error is DioException && error.error != null ? error.error : error;
  if (inner is NetworkException ||
      inner is NetworkFailure ||
      inner is SocketException ||
      inner is TimeoutException) {
    return LoadErrorKind.connection;
  }
  if (inner is NotFoundException || inner is NotFoundFailure) {
    return LoadErrorKind.missing;
  }
  if (inner is AuthenticationException || inner is AuthenticationFailure) {
    return LoadErrorKind.signedOut;
  }
  if (inner is AuthorizationException || inner is AuthorizationFailure) {
    return LoadErrorKind.forbidden;
  }
  if (inner is RateLimitException || inner is RateLimitFailure) {
    return LoadErrorKind.rateLimited;
  }
  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return LoadErrorKind.connection;
      case DioExceptionType.badResponse:
        return switch (error.response?.statusCode) {
          404 => LoadErrorKind.missing,
          401 => LoadErrorKind.signedOut,
          403 => LoadErrorKind.forbidden,
          429 => LoadErrorKind.rateLimited,
          _ => LoadErrorKind.server,
        };
      default:
        break;
    }
  }
  return LoadErrorKind.server;
}
