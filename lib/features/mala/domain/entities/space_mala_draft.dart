import 'package:equatable/equatable.dart';

/// What an admin typed into the Request a mala form, before it is sent.
class SpaceMalaDraft extends Equatable {
  const SpaceMalaDraft({
    required this.name,
    required this.script,
    this.pronunciations = const {},
    this.malaSkinId,
    this.beadsPerRound = defaultBeadsPerRound,
    this.notes = '',
  });

  /// The bead counts the form offers, in chip order.
  static const List<int> beadsPerRoundOptions = [108, 54, 27, 21];

  static const int defaultBeadsPerRound = 108;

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

  /// Beads in one round of the mala, one of [beadsPerRoundOptions].
  final int beadsPerRound;

  /// Anything the WeBuddhist team should know when reviewing the request.
  final String notes;

  /// A name, and the mantra in at least one form: its original script or a
  /// pronunciation.
  bool get canSubmit =>
      name.trim().isNotEmpty &&
      (script.trim().isNotEmpty ||
          pronunciations.values.any((p) => p.trim().isNotEmpty));

  @override
  List<Object?> get props => [
    name,
    script,
    pronunciations,
    malaSkinId,
    beadsPerRound,
    notes,
  ];
}
