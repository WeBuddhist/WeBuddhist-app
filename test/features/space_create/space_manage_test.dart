import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/config/protected_routes.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_profile.dart';
import 'package:flutter_pecha/features/group_profile/presentation/utils/group_profile_link_utils.dart';
import 'package:flutter_pecha/features/space_create/data/space_create_remote_datasource.dart';
import 'package:flutter_pecha/features/space_create/domain/space_create_draft.dart';
import 'package:flutter_pecha/features/space_create/domain/space_manage_models.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._onFetch);

  final Future<ResponseBody> Function(RequestOptions options) _onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _onFetch(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object? data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    data == null ? '' : jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

SpaceCreateRemoteDatasource _datasource(
  Future<ResponseBody> Function(RequestOptions) onFetch,
) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
  dio.httpClientAdapter = _FakeAdapter(onFetch);
  return SpaceCreateRemoteDatasource(dio: dio);
}

/// The manage view as v2 sends it: group_* keys already renamed.
const _manageJson = <String, dynamic>{
  'id': 'space-1',
  'slug': 'morning-sit',
  'space_type': 'COMMUNITY',
  'is_public': false,
  'status': 'PUBLISHED',
  'avatar_key': 'images/logo.webp',
  'avatar_url': 'https://cdn.test/logo.webp',
  'banner_key': null,
  'banner_url': null,
  'tradition': {'id': 't1', 'code': 'pali', 'name': 'Theravada'},
  'metadata': [
    {
      'id': 'm1',
      'title': 'Morning Sit',
      'sub_title': 'Daily',
      'description': 'Short',
      'description_long': '**We** sit together.',
      'language': 'EN',
    },
    {'id': 'm2', 'title': '晨坐', 'language': 'ZH-HANS'},
  ],
  'social_links': [
    {'id': 'l1', 'platform': 'facebook', 'url': 'https://facebook.com/sit'},
    {'id': 'l2', 'platform': 'email', 'url': 'sit@example.org'},
  ],
};

void main() {
  group('SpaceManageDetail.fromJson', () {
    test('reads texts, images, tradition and links', () {
      final detail = SpaceManageDetail.fromJson(_manageJson);

      expect(detail.id, 'space-1');
      expect(detail.isPublic, isFalse);
      expect(detail.avatarKey, 'images/logo.webp');
      expect(detail.avatarUrl, 'https://cdn.test/logo.webp');
      expect(detail.bannerKey, isNull);
      expect(detail.traditionCode, 'pali');
      expect(detail.texts.map((t) => t.language), ['en', 'zh-hans']);
      final en = detail.texts.first;
      expect(en.title, 'Morning Sit');
      expect(en.subTitle, 'Daily');
      expect(en.summary, 'Short');
      expect(en.description, '**We** sit together.');
      expect(detail.socialLinks, const [
        SpaceSocialLink(platform: 'facebook', url: 'https://facebook.com/sit'),
        SpaceSocialLink(platform: 'email', url: 'sit@example.org'),
      ]);
    });

    test('takes a single metadata object as one language', () {
      final detail = SpaceManageDetail.fromJson({
        'id': 'space-1',
        'metadata': {'title': 'Solo', 'language': 'BO'},
      });

      expect(detail.texts.single.language, 'bo');
      expect(detail.texts.single.title, 'Solo');
      expect(detail.socialLinks, isEmpty);
      expect(detail.traditionCode, isNull);
    });
  });

  group('UpdateSpaceRequest.toJson', () {
    test('sends only the fields that changed', () {
      const request = UpdateSpaceRequest(isPublic: true);
      expect(request.isEmpty, isFalse);
      expect(request.toJson(), {'is_public': true});
    });

    test('is empty when nothing changed', () {
      expect(const UpdateSpaceRequest().isEmpty, isTrue);
      expect(const UpdateSpaceRequest().toJson(), isEmpty);
    });

    test('keeps the Studio-only texts when it sends metadata', () {
      const request = UpdateSpaceRequest(
        metadata: [
          SpaceMetadataInput(
            language: 'en',
            title: 'Morning Sit',
            subTitle: 'Daily',
            summary: 'Short',
            description: 'New text',
          ),
        ],
        avatarKey: 'images/new.webp',
        traditionCode: 'tibetan',
      );

      expect(request.toJson(), {
        'metadata': [
          {
            'language': 'EN',
            'title': 'Morning Sit',
            'sub_title': 'Daily',
            'description': 'Short',
            'description_long': 'New text',
          },
        ],
        'avatar_key': 'images/new.webp',
        'tradition_code': 'tibetan',
      });
    });
  });

  group('SpaceLinkPlatforms.isValid', () {
    test('needs a URL', () {
      expect(
        SpaceLinkPlatforms.isValid(SpaceLinkPlatforms.website, '  '),
        isFalse,
      );
    });

    test('a website must be a web address, an email an address', () {
      bool valid(String platform, String url) =>
          SpaceLinkPlatforms.isValid(platform, url);
      const website = SpaceLinkPlatforms.website;
      const email = SpaceLinkPlatforms.email;

      expect(valid(website, 'https://a.org'), isTrue);
      expect(valid(website, 'www.a.org'), isTrue, reason: 'gets https://');
      expect(valid(website, 'not a link'), isFalse);
      expect(valid(website, 'sit'), isFalse);
      expect(valid(website, 'ftp://a.org'), isFalse);
      expect(valid(email, 'sit@a.org'), isTrue);
      expect(valid(email, 'mailto:sit@a.org'), isTrue);
      expect(valid(email, 'sit'), isFalse);
    });

    test('a web link without a scheme is saved with https://', () {
      String normalized(String platform, String url) =>
          SpaceLinkPlatforms.normalized(platform, url);

      expect(normalized('website', ' www.a.org '), 'https://www.a.org');
      expect(
        normalized('facebook', 'facebook.com/sit'),
        'https://facebook.com/sit',
      );
      expect(normalized('website', 'http://a.org'), 'http://a.org');
      expect(normalized('email', ' sit@a.org '), 'sit@a.org');
    });

    test('a social link must be on its own site, as Studio checks', () {
      expect(
        SpaceLinkPlatforms.isValid(
          SpaceLinkPlatforms.facebook,
          'https://instagram.com/sit',
        ),
        isFalse,
      );
      expect(
        SpaceLinkPlatforms.isValid(
          SpaceLinkPlatforms.x,
          'https://twitter.com/s',
        ),
        isTrue,
      );
      expect(
        SpaceLinkPlatforms.isValid(
          SpaceLinkPlatforms.youtube,
          'https://youtu.be/v',
        ),
        isTrue,
      );
    });

    test('links trim their URL on the way out', () {
      expect(
        const SpaceSocialLink(
          platform: 'website',
          url: ' https://a.org ',
        ).toJson(),
        {'platform': 'website', 'url': 'https://a.org'},
      );
    });
  });

  group('SpaceCreateRemoteDatasource, managing a space (v2)', () {
    test('fetchSpaceForEdit reads the manage view', () async {
      late RequestOptions sent;
      final datasource = _datasource((options) async {
        sent = options;
        return _json(_manageJson);
      });

      final detail = await datasource.fetchSpaceForEdit('space-1');

      expect(detail.id, 'space-1');
      expect(sent.method, 'GET');
      expect(sent.path, '${ApiConfig.spacesV2Path}/space-1');
      expect(sent.queryParameters['view'], 'manage');
    });

    test('updateSpace patches only the changed fields', () async {
      late RequestOptions sent;
      final datasource = _datasource((options) async {
        sent = options;
        return _json(_manageJson);
      });

      await datasource.updateSpace(
        'space-1',
        const UpdateSpaceRequest(traditionCode: 'chinese'),
      );

      expect(sent.method, 'PATCH');
      expect(sent.path, '${ApiConfig.spacesV2Path}/space-1');
      expect(sent.data, {'tradition_code': 'chinese'});
    });

    test('replaceSocialLinks puts the whole list', () async {
      late RequestOptions sent;
      final datasource = _datasource((options) async {
        sent = options;
        return _json({'social_links': []});
      });

      await datasource.replaceSocialLinks('space-1', const [
        SpaceSocialLink(platform: 'x.com', url: 'https://x.com/sit'),
      ]);

      expect(sent.method, 'PUT');
      expect(sent.path, '${ApiConfig.spacesV2Path}/space-1/social-links');
      expect(sent.data, {
        'social_links': [
          {'platform': 'x.com', 'url': 'https://x.com/sit'},
        ],
      });
    });

    test('deleteSpace deletes the space', () async {
      late RequestOptions sent;
      final datasource = _datasource((options) async {
        sent = options;
        return _json(null, statusCode: 204);
      });

      await datasource.deleteSpace('space-1');

      expect(sent.method, 'DELETE');
      expect(sent.path, '${ApiConfig.spacesV2Path}/space-1');
    });
  });

  test('managing calls and push settings send the sign-in token', () {
    bool sendsToken(String path) =>
        ProtectedRoutes.isProtected(path) || ProtectedRoutes.isOptional(path);

    expect(sendsToken('${ApiConfig.spacesV2Path}/space-1'), isTrue);
    expect(
      sendsToken('${ApiConfig.spacesV2Path}/space-1/social-links'),
      isTrue,
    );
    expect(
      ProtectedRoutes.isProtected(
        '${ApiConfig.spaceNotificationPreferencesV2Path}/space-1',
      ),
      isTrue,
    );
  });

  group('GroupProfileLinkUtils.launchUrl', () {
    GroupProfileSocialLink link(String platform, String url) =>
        GroupProfileSocialLink(id: 'l', platform: platform, url: url);

    test('opens an email link in the mail app', () {
      expect(
        GroupProfileLinkUtils.launchUrl(link('email', ' sit@a.org ')),
        'mailto:sit@a.org',
      );
      expect(
        GroupProfileLinkUtils.launchUrl(link('email', 'mailto:sit@a.org')),
        'mailto:sit@a.org',
      );
    });

    test('leaves web links as they are', () {
      expect(
        GroupProfileLinkUtils.launchUrl(link('x.com', 'https://x.com/sit')),
        'https://x.com/sit',
      );
    });

    test('opens a web link saved without a scheme as https', () {
      expect(
        GroupProfileLinkUtils.launchUrl(link('website', 'www.sit.org')),
        'https://www.sit.org',
      );
    });
  });
}
