import 'package:equatable/equatable.dart';

/// Where a space's mala request is in the WeBuddhist team's review.
enum MalaRequestStatus {
  /// Sent, and waiting for the team.
  inReview,

  /// The team sent it back with a [MalaRequest.reply]; the space can edit
  /// and resend it.
  changesRequested,

  /// Published; see [MalaRequest.mantraId].
  approved,

  rejected,

  /// A status this app version does not know yet.
  unknown;

  /// The API's value (`IN_REVIEW`, ...); anything else is [unknown].
  static MalaRequestStatus fromApi(String? value) => switch (value) {
    'IN_REVIEW' => inReview,
    'CHANGES_REQUESTED' => changesRequested,
    'APPROVED' => approved,
    'REJECTED' => rejected,
    _ => unknown,
  };
}

/// A mala a space asked the WeBuddhist team for
/// (`/v2/spaces/{space_id}/mala-requests`).
class MalaRequest extends Equatable {
  const MalaRequest({
    required this.id,
    required this.spaceId,
    required this.status,
    required this.name,
    required this.beadsPerRound,
    this.malaSkinId,
    this.malaSkinUrl,
    this.notes,
    this.reply,
    this.mantraId,
    this.submittedAt,
  });

  final String id;
  final String spaceId;
  final MalaRequestStatus status;

  /// The mala's name as sent.
  final String name;

  final int beadsPerRound;

  /// The bead skin asked for; null leaves it to the server's default.
  final String? malaSkinId;

  /// Presigned and expiring, so never stored.
  final String? malaSkinUrl;

  final String? notes;

  /// The team's answer, e.g. what to change.
  final String? reply;

  /// The published mala, once [MalaRequestStatus.approved].
  final String? mantraId;

  final DateTime? submittedAt;

  @override
  List<Object?> get props => [
    id,
    spaceId,
    status,
    name,
    beadsPerRound,
    malaSkinId,
    malaSkinUrl,
    notes,
    reply,
    mantraId,
    submittedAt,
  ];
}
