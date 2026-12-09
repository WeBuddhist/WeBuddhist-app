import 'package:equatable/equatable.dart';
import 'package:flutter_pecha/shared/domain/value_objects/responsive_image.dart';

/// A mala a space added for its members (`GET /v2/mantras?owner_type=space`),
/// in one language: the metadata entry for the content language, else
/// English, else the first one.
class SpaceMala extends Equatable {
  const SpaceMala({
    required this.id,
    required this.title,
    required this.text,
    this.pronunciation,
    this.beadImageUrl,
    this.deityImage,
  });

  /// The mantra id.
  final String id;

  /// The mala's name.
  final String title;

  /// The mantra in its original script.
  final String text;

  final String? pronunciation;

  /// Presigned and expiring, so never stored.
  final String? beadImageUrl;

  final ResponsiveImage? deityImage;

  @override
  List<Object?> get props => [
    id,
    title,
    text,
    pronunciation,
    beadImageUrl,
    deityImage,
  ];
}
