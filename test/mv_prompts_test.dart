import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/core/api_client.dart';
import 'package:lumen_labs_admin/data/admin_repository.dart';
import 'package:lumen_labs_admin/models/mv_prompts.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';
import 'package:lumen_labs_admin/pages/app/melodeer/prompts_page.dart';
import 'package:lumen_labs_admin/pages/shell_page.dart';

MvPromptSet sample({String? published}) => MvPromptSet.fromJson({
  'catalog': {
    'prompts': [
      for (final key in [
        'analysis',
        'story',
        'director',
        'storyboard',
        'image',
        'video',
      ])
        {
          'promptCode': 'melodeer.mv.$key',
          'displayName': key,
          'capability': 'TEXT',
          'templates': {'userPrompt': '$key {title} {"shots":[]}'},
          'variables': [
            {'name': 'title', 'label': '歌名', 'example': '雨天的咖啡馆'},
          ],
        },
    ],
  },
  'revision': published == null ? 'initial' : 'changed',
  'overrides': {'storyboard': ?published},
  'history': {},
});

class _Repo extends AdminRepository {
  _Repo()
    : super(
        api: ApiClient(baseUrl: 'http://localhost', appCode: 'melodeer'),
        operator: 'admin',
      );
  int saves = 0;
  @override
  Future<MvPromptSet> mvPrompts() async => sample();
  @override
  Future<MvPromptSet> publishMvPrompt(
    String key,
    String revision,
    String? template,
  ) async {
    expect(key, 'storyboard');
    expect(revision, 'initial');
    saves++;
    return sample(published: template);
  }
}

void main() {
  test('独立入口只对小鹿写歌展示', () {
    expect(
      visibleAdminSectionsForAppCode('melodeer'),
      contains(AdminSection.melodeerPrompts),
    );
    expect(
      visibleAdminSectionsForAppCode('solfeggio'),
      isNot(contains(AdminSection.melodeerPrompts)),
    );
  });
  test('导入导出保留变量、样例和未编辑项，拒绝跨应用和缺失变量', () {
    final d = sample();
    final p = d.prompts[3];
    final raw = d.exportJson({'storyboard': 'new {title}'});
    expect(d.readDrafts(raw)['storyboard'], 'new {title}');
    expect(d.readDrafts(raw)['video'], d.prompts.last.fallback);
    expect(p.preview(p.fallback), 'storyboard 雨天的咖啡馆 {"shots":[]}');
    expect(
      () => d.readDrafts(raw.replaceFirst('melodeer', 'catdrama')),
      throwsFormatException,
    );
    expect(
      () => d.readDrafts(raw.replaceFirst('{title}', '{oops}')),
      throwsFormatException,
    );
    expect(
      () => d.readDrafts(
        raw.replaceFirst('melodeer.mv.image', 'melodeer.mv.video'),
      ),
      throwsFormatException,
    );
  });
  test('旧三项导入不覆盖新模板，选填变量允许旧模板省略', () {
    final d = sample();
    final legacy = d.readDrafts(
      '{"storyboard":"{title}","image":"{title}","video":"{title}"}',
    );
    expect(d.prompts, hasLength(6));
    expect(
      d.readDrafts(
        jsonEncode({...legacy, 'story': '{title}', 'director': '{title}'}),
      ),
      hasLength(5),
    );
    expect(legacy.keys, unorderedEquals(['storyboard', 'image', 'video']));
    final p = MvPrompt({
      'variables': [
        {'name': 'story'},
        {'name': 'idea', 'required': false},
      ],
    });
    expect(p.problem('{story}'), isNull);
    expect(p.problem('{idea}'), isNotNull);
    expect(p.problem('{story} {bad}'), isNotNull);
    expect(d.readDrafts(d.exportJson({})), hasLength(6));
  });
  testWidgets('草稿可跨模板切换，预览不提交，确认后只发布当前模板', (t) async {
    t.view.physicalSize = const Size(1300, 1300);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final repo = _Repo();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MelodeerPromptsPage(repository: repo)),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('story'), findsWidgets);
    expect(find.text('director'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(6));
    await t.tap(find.text('storyboard'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), 'hello {title}');
    await t.pumpAndSettle();
    Future<void> tap(String label) async {
      final f = find.text(label).first;
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap('image');
    await tap('storyboard · 草稿');
    await tap('示例预览');
    expect(find.text('hello 雨天的咖啡馆'), findsOneWidget);
    await tap('发布');
    expect(repo.saves, 0);
    await tap('确认发布');
    expect(repo.saves, 1);
    expect(find.text('storyboard · 草稿'), findsNothing);
  });
}
