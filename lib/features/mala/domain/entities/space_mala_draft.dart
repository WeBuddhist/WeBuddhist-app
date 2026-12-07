import 'package:equatable/equatable.dart';

/// What an admin typed into the Add a mala form, before it is sent.
class SpaceMalaDraft extends Equatable {
  const SpaceMalaDraft({
    required this.name,
    required this.script,
    this.pronunciations = const {},
    this.malaSkinId,
  });

  /// The mala's name, sent as the `title` of every language.
  final String name;

  /// The mantra in its original script, sent as the `mantra` of every
  /// language.
  final String script;

  /// How the mantra sounds, by app language code (`en`, `bo`, `zh-hans` ...).
  /// Each language becomes one metadata entry.
  final Map<String, String> pronunciations;

  /// The bead skin picked in Bead style; null keeps the server's default.
  final String? malaSkinId;

  /// A name and the original script are all a mala needs.
  bool get canSubmit => name.trim().isNotEmpty && script.trim().isNotEmpty;

  @override
  List<Object?> get props => [name, script, pronunciations, malaSkinId];
}
