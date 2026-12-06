import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/group_profile/data/models/group_event_model.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/onboarding/application/event_tradition_service.dart';
import 'package:flutter_pecha/features/onboarding/data/datasource/onboarding_remote_datasource.dart';
import 'package:flutter_pecha/features/onboarding/data/models/tradition_models.dart';
import 'package:flutter_test/flutter_test.dart';

class _Onboarding extends OnboardingRemoteDatasource {
  _Onboarding({this.fails = false}) : super(dio: Dio());

  final bool fails;
  final saved = <String>[];

  @override
  Future<void> saveUserTradition(SaveTraditionRequest request) async {
    if (fails) throw Exception('boom');
    saved.add(request.traditionCode);
  }
}

void main() {
  const theravadaEvent = GroupEvent(
    id: 'e1',
    groupId: 'space-1',
    traditionCode: 'pali',
  );

  test("saves the event's space tradition", () async {
    final onboarding = _Onboarding();
    final service = EventTraditionService(onboarding: onboarding);

    expect(await service.saveEventTradition(theravadaEvent), isTrue);
    expect(onboarding.saved, ['pali']);
  });

  test('an event without a tradition saves nothing', () async {
    final onboarding = _Onboarding();
    final service = EventTraditionService(onboarding: onboarding);

    expect(
      await service.saveEventTradition(
        const GroupEvent(id: 'e1', groupId: 'space-1'),
      ),
      isFalse,
    );
    expect(onboarding.saved, isEmpty);
  });

  test('a rejected save reads as false', () async {
    final service = EventTraditionService(onboarding: _Onboarding(fails: true));

    expect(await service.saveEventTradition(theravadaEvent), isFalse);
  });

  test('the v2 event detail carries its space and tradition', () {
    final event =
        GroupEventModel.fromJson(const {
          'id': 'e1',
          'space_id': 'space-1',
          'space_name': 'ITCC',
          'space_avatar_url': 'https://a.test/s.png',
          'space_tradition': {'id': 't-1', 'code': 'pali', 'name': 'Theravada'},
        }).toEntity();

    expect(event.groupId, 'space-1');
    expect(event.groupName, 'ITCC');
    expect(event.groupAvatarUrl, 'https://a.test/s.png');
    expect(event.traditionCode, 'pali');
  });
}
