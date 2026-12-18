import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/api_client.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';

UserFeedback _parse(String type) => UserFeedback.fromJson({
  'id': 1,
  'userId': 2,
  'appCode': 'melodeer',
  'type': type,
  'content': '[举报] 作品 9 · 版本 1 · 原因 hate · ',
  'status': 'PENDING',
});

void main() {
  group('反馈类型（小鹿写歌举报只加不改）', () {
    test('SONG_REPORT 解析为举报，后端取值保持 SONG_REPORT', () {
      final feedback = _parse('SONG_REPORT');
      expect(feedback.type, FeedbackType.songReport);
      expect(feedback.typeText, '举报');
      expect(feedback.type.code, 'SONG_REPORT');
    });

    test('原有类型解析、显示和后端取值不变（钢琴视奏不受影响）', () {
      const expected = {
        'SUGGESTION': (FeedbackType.suggestion, '功能建议'),
        'BUG': (FeedbackType.bug, '问题反馈'),
        'COMPLAINT': (FeedbackType.complaint, '投诉'),
        'OTHER': (FeedbackType.other, '其他'),
      };
      expected.forEach((raw, value) {
        final feedback = _parse(raw);
        expect(feedback.type, value.$1);
        expect(feedback.typeText, value.$2);
        expect(feedback.type.code, raw);
      });
      expect(_parse('UNKNOWN').type, FeedbackType.other);
    });

    test('更新举报反馈时 type 原样回传 SONG_REPORT', () async {
      Object? sentType;
      final api = ApiClient(
        baseUrl: 'http://localhost',
        token: 'token',
        appCode: 'melodeer',
        httpClientAdapter: _StubAdapter((request) async {
          expect(request.path, '/api/admin/users/upFeedBack');
          sentType = (request.data as Map<String, Object?>)['type'];
          return ResponseBody.fromString(
            jsonEncode({'code': 200, 'data': 1}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }),
      );
      await api.updateFeedback(_parse('SONG_REPORT'));
      expect(sentType, 'SONG_REPORT');
      await api.updateFeedback(_parse('SUGGESTION'));
      expect(sentType, 'SUGGESTION');
    });
  });
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions request) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}
