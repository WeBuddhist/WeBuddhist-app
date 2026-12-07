import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/onboarding/data/datasource/onboarding_remote_datasource.dart';
import 'package:flutter_pecha/features/onboarding/data/models/tradition_models.dart';
import 'package:flutter_pecha/features/onboarding/presentation/providers/onboarding_datasource_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final _logger = AppLogger('EventTraditionService');

/// Picking an event on the onboarding live events page stands in for the
/// Tradition page: the user's tradition becomes the one of the space that
/// runs the event.
class EventTraditionService {
  EventTraditionService({required OnboardingRemoteDatasource onboarding})
    : _onboarding = onboarding;

  final OnboardingRemoteDatasource _onboarding;

  /// Saves the tradition of [event]'s space ([GroupEvent.traditionCode], from
  /// the v2 event detail) as the user's tradition. Best effort: returns
  /// false, and saves nothing, when the event has no tradition or the save
  /// fails.
  Future<bool> saveEventTradition(GroupEvent event) async {
    final code = event.traditionCode?.trim();
    if (code == null || code.isEmpty) {
      _logger.warning('Event ${event.id} has no space tradition; none saved');
      return false;
    }
    try {
      await _onboarding.saveUserTradition(
        SaveTraditionRequest(traditionCode: code),
      );
      return true;
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to save tradition $code for event ${event.id}',
        e,
        stackTrace,
      );
      return false;
    }
  }
}

final eventTraditionServiceProvider = Provider<EventTraditionService>((ref) {
  return EventTraditionService(
    onboarding: ref.watch(onboardingRemoteDatasourceProvider),
  );
});
