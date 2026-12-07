import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/auth/domain/entities/guest_sign_in.dart';
import 'package:flutter_pecha/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_pecha/shared/domain/base_classes/usecase.dart';
import 'package:fpdart/fpdart.dart';

class StartGuestAccountParams {
  const StartGuestAccountParams({this.name});

  /// Needed only when the device has no guest yet.
  final String? name;
}

/// Signs this device's guest in, making the guest first when there is none.
///
/// Fails with a `LoginFailure` whose reason is
/// `LoginFailureReason.guestNameRequired` when a new guest needs [name].
class StartGuestAccountUseCase
    extends UseCase<GuestSignIn, StartGuestAccountParams> {
  StartGuestAccountUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, GuestSignIn>> call(StartGuestAccountParams params) =>
      _repository.loginAsGuest(name: params.name);
}
