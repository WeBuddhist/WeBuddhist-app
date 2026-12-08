import 'package:equatable/equatable.dart';
import 'package:flutter_pecha/features/auth/domain/entities/auth_credentials.dart';

/// A guest signed in with their account on the backend (`POST /auth/guest`).
class GuestSignIn extends Equatable {
  const GuestSignIn({required this.credentials, required this.isNew});

  /// The guest's session tokens.
  final AuthCredentials credentials;

  /// The guest was made by this sign-in; false when the device's key
  /// brought back one made before.
  final bool isNew;

  @override
  List<Object?> get props => [credentials, isNew];
}
