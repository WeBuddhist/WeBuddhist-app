import 'package:flutter/services.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/features/onboarding/data/models/tradition_models.dart';
import 'package:flutter_pecha/features/space_create/data/space_create_remote_datasource.dart';
import 'package:flutter_pecha/features/space_create/domain/space_create_draft.dart';
import 'package:flutter_pecha/features/space_create/domain/space_manage_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final spaceCreateRemoteDatasourceProvider =
    Provider<SpaceCreateRemoteDatasource>((ref) {
      return SpaceCreateRemoteDatasource(dio: ref.watch(dioProvider));
    });

/// Theravada, Mahayana, Vajrayana: the design's order, whatever order the
/// API sends. Codes it doesn't know go last.
const _traditionOrder = ['pali', 'chinese', 'tibetan'];

/// The traditions a new space can practise in.
final spaceTraditionsProvider = FutureProvider.autoDispose<List<Tradition>>((
  ref,
) async {
  final traditions =
      await ref.watch(spaceCreateRemoteDatasourceProvider).fetchTraditions();
  int rank(Tradition t) {
    final index = _traditionOrder.indexOf(t.code);
    return index < 0 ? _traditionOrder.length : index;
  }

  return [...traditions]..sort((a, b) => rank(a).compareTo(rank(b)));
});

/// The space's current details for the Edit space form, read fresh each time
/// the form opens.
final spaceManageDetailProvider = FutureProvider.autoDispose
    .family<SpaceManageDetail, String>((ref, spaceId) {
      return ref
          .watch(spaceCreateRemoteDatasourceProvider)
          .fetchSpaceForEdit(spaceId);
    });

/// Uploads a picked logo or banner and returns its key. A preset is read
/// from the bundle and sent as a PNG, as a photo would be; the space's own
/// image is not uploaded again.
Future<String> uploadSpaceImage(
  SpaceCreateRemoteDatasource datasource,
  SpaceImage image,
) async {
  switch (image) {
    case SpaceImageFile(:final file):
      return datasource.uploadImageFile(file);
    case SpaceImagePreset(:final preset):
      final data = await rootBundle.load(preset.assetPath);
      return datasource.uploadImageBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        '${preset.id}.png',
      );
    case SpaceImageRemote(:final key):
      return key;
  }
}
