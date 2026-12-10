# Error Message Mapper Implementation

## Overview

`ErrorMessageMapper` is a static helper that turns a `Failure` / `Exception` /
arbitrary error into a string for the UI, plus a few classification helpers.

> **Status (Oct 2026):** this doc originally described a January 2026 version
> with per-type friendly copy, context-specific prefixes (`context: 'chat'`…)
> and an integration into an "AI feature". That AI feature no longer exists in
> the app and the mapper was simplified. The sections below describe the
> current code. In the app it is currently used only by
> `lib/features/more/presentation/edit_profile_screen.dart`
> (`isNetworkError`).
>
> **Status (Dec 2026, issue #1309):** screens no longer show
> `Failure.message` or `error.toString()`. What a person reads comes from
> `lib/core/error/user_error_text.dart`, described first below.
> `ErrorMessageMapper` is unchanged and is not the way to get user-facing
> text.

---

## What the person reads: `user_error_text.dart`

`Failure.message` and `error.toString()` are **log text**. They hold the
server's `detail`, status codes, exception names and context prefixes such as
`getPlans: `. They must never reach a `Text` or a SnackBar.

**Location**: `lib/core/error/user_error_text.dart` (text) and
`lib/core/error/load_error_kind.dart` (the cause).

`loadErrorKindOf(error)` gives the cause of any error (a `DioException`, an
app exception, a `Failure`, anything thrown) as a `LoadErrorKind`. The helpers
turn that cause into a translated string and return nothing that came from
the error itself:

```dart
loadErrorText(l10n, error)            // a list, panel or page failed to load
loadErrorKindText(l10n, kind)         // the same, when only the kind was kept
loadErrorKindTitle(l10n, kind)        // its heading; null for "nothing there"
actionErrorText(l10n, error)          // a save, delete or send failed (SnackBar)
actionErrorTextOr(l10n, error, own)   // the same, for a screen with its own
                                      // "Couldn't …" message
```

Only a failed connection says "check your connection":

| Cause (`LoadErrorKind`) | Failed to load | Failed action |
|---|---|---|
| `connection`: offline, timeout | `error_offline_title` + `unableToLoad` | `error_offline_message` |
| `server`: 5xx, 422, anything unknown | `error_server_title` + `error_server_message` | `error_server_message` |
| `missing`: 404 | `noContentAvailable` | `error_server_message` |
| `signedOut`: 401 (a refused session or API key) | `error_server_title` + `error_server_message` | `error_server_message` |
| `forbidden`: 403 | `error_no_permission` | `error_no_permission` |
| `rateLimited`: 429 | `error_too_many_requests` | `error_too_many_requests` |
| a 400/409 refusal with no known code | — | `something_went_wrong` |

`actionErrorTextOr` shows the screen's own message for `server` and `missing`
and the row above for the causes a person can act on.

Rules for new code:

- A screen that knows an error's `code` (`ValidationFailure.code`) shows its
  own translated message first and falls back to one of the helpers.
- A provider that keeps only `String? error` loses the cause. Keep a
  `LoadErrorKind? errorKind` beside it (`loadErrorKindOf(failure)`), as
  `PracticeRecitationsState`, `PlanSearchState` and `SeriesSearchState` do.
- Do not wrap an error in a new `Exception('…: $e')` or
  `Exception(failure.message)`: that turns the typed error into text and every
  cause becomes "server". Rethrow it, or throw the `Failure` itself.
- `ErrorStateWidget` (`lib/core/widgets/error_state_widget.dart`) picks its
  title and message the same way; pass it the error object, not a string, when
  you have one.

---

## Implementation Details

### 1. Core Utility: `ErrorMessageMapper`

**Location**: `lib/core/error/error_message_mapper.dart`

**Key Methods**:

```dart
static String mapFailure(Failure failure)      // returns failure.message
static String mapException(Exception e)        // fixed English string per AppException type
static String map(dynamic error)               // Failure → mapFailure, Exception → mapException
static String getDisplayMessage(dynamic error, {String? context}) // `context` is unused

static bool isNetworkError(dynamic error)
static bool isTimeoutError(dynamic error)
static bool isAuthError(dynamic error)
static bool isRetryable(dynamic error)
```

### 2. Error Types Handled

#### Failure objects (`lib/core/error/failures.dart`)

Every known `Failure` subtype (`NetworkFailure`, `ServerFailure`,
`CacheFailure`, `ValidationFailure`, `AuthenticationFailure`,
`AuthorizationFailure`, `NotFoundFailure`, `PairingFailure`,
`RateLimitFailure`, `UnknownFailure`) is passed through as `failure.message`
— there is no per-type rewording.

#### Exceptions

- `TimeoutException` → "Request timed out. Please try again."
- `SocketException` → "No internet connection. Please check your network settings."
- `FormatException` → "Invalid data format. Please try again."
- `HttpException` → "Service error. Please try again later."
- App exceptions from `lib/core/error/exceptions.dart` (`NetworkException`,
  `ServerException`, `AuthenticationException`, …) → one fixed English
  message each via `mapException` (`ValidationException` keeps its own message).

There is no HTTP-status-code or free-form error-string mapping any more, and
the strings are **not localized**.

### 3. Classification helpers

`isNetworkError`, `isTimeoutError`, `isAuthError` and `isRetryable` check the
type first and then fall back to substring matching on `toString()`
(e.g. `'timeout'`, `'socket'`, `'401'`, `'503'`).

### Where HTTP errors are converted

- `ErrorInterceptor` (`lib/core/network/interceptors/error_interceptor.dart`)
  turns `DioException`s into typed app exceptions (400/409 → `ValidationException`
  with the server `code`, 401 → `AuthenticationException`, 403 →
  `AuthorizationException`, 404 → `NotFoundException` keeping the server reason,
  429 → `RateLimitException`, 5xx → `ServerException`).
- `ExceptionMapper` (`lib/core/error/exception_mapper.dart`) maps those
  exceptions to `Failure`s in repositories.

---

## Testing

- `test/core/utils/error_message_mapper_test.dart`: `ErrorMessageMapper`'s
  pass-through behaviour (24 tests, passing as of Dec 2026).
- `test/core/error/load_error_kind_test.dart`: the cause of each kind of error.
- `test/core/error/user_error_text_test.dart`: the text per cause, and that
  nothing from the error itself is returned.
- `test/core/widgets/error_state_widget_test.dart`: the shared error page.

---

## Usage Examples

```dart
// The failure's own text, for a log line. Not for the screen: see
// user_error_text.dart above.
final message = ErrorMessageMapper.map(failure);

// Branch on connectivity.
if (ErrorMessageMapper.isNetworkError(error)) {
  showOfflineMessage();
}
```

---

## Best Practices

- Don't show `Failure.message`, `error.toString()` or stack traces to users:
  use `user_error_text.dart` (above) and log the rest.
- Don't rely on `getDisplayMessage(..., context:)` — the parameter is ignored.
