/// License values the library uses on texts (`LibraryText.license`).
abstract final class LibraryLicense {
  static const String cc0 = 'cc0';
  static const String publicDomain = 'public';

  /// The only licenses the app shows: anything else, `unknown` included, may
  /// be copyrighted. Sent as repeated `license` keys (any of them matches).
  static const List<String> allowed = [cc0, publicDomain];

  /// Screen-cache param for lists filtered by [allowed]. Lists stored before
  /// the filter (or under another allowed set) have a different key, so they
  /// are never shown again, not even offline.
  static final String cacheKeyParam = 'license-${allowed.join('-')}';
}
