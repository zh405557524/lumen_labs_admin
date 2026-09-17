import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../page_helpers.dart';

class OfferHunterPage extends StatefulWidget {
  const OfferHunterPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<OfferHunterPage> createState() => _OfferHunterPageState();
}

class _OfferHunterPageState extends State<OfferHunterPage>
    with SingleTickerProviderStateMixin {
  late final TabController tabController;
  OfferHunterDashboard? dashboard;
  List<OfferHunterCategory> categories = [];
  List<OfferHunterPoint> points = [];
  List<OfferHunterQuestion> questions = [];
  String? categoryId;
  String? error;
  bool loading = true;
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final values = await Future.wait<dynamic>([
        widget.repository.api.offerHunterDashboard(),
        widget.repository.api.offerHunterCategories(),
        widget.repository.api.offerHunterPoints(categoryId: categoryId),
        widget.repository.api.offerHunterQuestions(categoryId: categoryId),
      ]);
      if (!mounted) return;
      setState(() {
        dashboard = values[0] as OfferHunterDashboard;
        categories = values[1] as List<OfferHunterCategory>;
        points = values[2] as List<OfferHunterPoint>;
        questions = values[3] as List<OfferHunterQuestion>;
      });
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _seed() async {
    await _submit(() async {
      await widget.repository.api.seedOfferHunterDefaultContent();
      await _load();
    }, '默认内容已幂等导入');
  }

  Future<void> _editPoint([OfferHunterPoint? item]) async {
    OfferHunterPoint? detail = item;
    if (item != null) {
      try {
        detail = await widget.repository.api.offerHunterPointDetail(
          item.pointId,
        );
      } catch (value) {
        _showError(value);
        return;
      }
    }
    if (!mounted) return;
    final payload = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _PointDialog(categories: categories, original: detail),
    );
    if (payload == null) return;
    await _submit(() async {
      await widget.repository.api.saveOfferHunterPoint(payload: payload);
      await _load();
    }, item == null ? '知识点已创建' : '知识点已更新');
  }

  Future<void> _publishPoint(OfferHunterPoint item) async {
    await _submit(() async {
      await widget.repository.api.publishOfferHunterPoint(
        pointId: item.pointId,
        published: !item.published,
      );
      await _load();
    }, item.published ? '知识点已下架' : '知识点已发布');
  }

  Future<void> _editQuestion([OfferHunterQuestion? item]) async {
    final payload = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _QuestionDialog(
        categories: categories,
        points: points,
        original: item,
      ),
    );
    if (payload == null) return;
    await _submit(() async {
      await widget.repository.api.saveOfferHunterQuestion(payload: payload);
      await _load();
    }, item == null ? '题目已创建' : '题目已更新');
  }

  Future<void> _publishQuestion(OfferHunterQuestion item) async {
    await _submit(() async {
      await widget.repository.api.publishOfferHunterQuestion(
        questionId: item.questionId,
        published: !item.published,
      );
      await _load();
    }, item.published ? '题目已下架' : '题目已发布');
  }

  Future<void> _submit(Future<void> Function() action, String success) async {
    if (submitting) return;
    setState(() => submitting = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(success)));
    } catch (value) {
      _showError(value);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  void _showError(Object value) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(readableError(value))));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Colors.white,
          child: TabBar(
            controller: tabController,
            tabs: const [
              Tab(text: '内容概览'),
              Tab(text: '知识点'),
              Tab(text: '面试题'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: tabController,
            children: [_overview(), _points(), _questions()],
          ),
        ),
      ],
    );
  }

  Widget _overview() {
    final data = dashboard;
    return PageBody(
      children: [
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '内容概览',
          trailing: FilledButton.icon(
            onPressed: submitting ? null : _seed,
            icon: const Icon(Icons.download_for_offline_outlined),
            label: const Text('导入默认内容'),
          ),
          child: loading && data == null
              ? const Center(child: CircularProgressIndicator())
              : data == null
              ? const EmptyState(label: '暂无内容统计')
              : Wrap(
                  spacing: 18,
                  runSpacing: 18,
                  children: [
                    _Stat('当前版本', data.activeVersion),
                    _Stat('分类', '${data.categories}'),
                    _Stat('模块', '${data.modules}'),
                    _Stat('知识点', '${data.publishedPoints}/${data.points} 已发布'),
                    _Stat(
                      '面试题',
                      '${data.publishedQuestions}/${data.questions} 已发布',
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _filter() {
    return FilterCard(
      title: '内容筛选',
      children: [
        SizedBox(
          width: 260,
          child: DropdownButtonFormField<String?>(
            initialValue: categoryId,
            decoration: const InputDecoration(hintText: '全部分类'),
            items: [
              const DropdownMenuItem(value: null, child: Text('全部分类')),
              for (final item in categories)
                DropdownMenuItem(
                  value: item.categoryId,
                  child: Text(item.title),
                ),
            ],
            onChanged: (value) {
              setState(() => categoryId = value);
              _load();
            },
          ),
        ),
        if (loading)
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
      ],
    );
  }

  Widget _points() {
    return PageBody(
      children: [
        _filter(),
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '知识点（${points.length}）',
          trailing: FilledButton.icon(
            onPressed: submitting ? null : () => _editPoint(),
            icon: const Icon(Icons.add),
            label: const Text('新增知识点'),
          ),
          child: points.isEmpty && !loading
              ? const EmptyState(label: '暂无知识点')
              : AdminDataTable(
                  minWidth: 1120,
                  columns: const [
                    '标题',
                    '分类',
                    '难度',
                    '学习时长',
                    '题目数',
                    '排序',
                    '状态',
                    '操作',
                  ],
                  rows: [
                    for (final item in points)
                      DataRow(
                        cells: [
                          DataCell(Text('${item.title}\n${item.summary}')),
                          DataCell(Text(item.categoryId)),
                          DataCell(Text(item.difficulty)),
                          DataCell(Text('${item.estimatedMinutes} 分钟')),
                          DataCell(Text('${item.questionCount}')),
                          DataCell(Text('${item.sortOrder}')),
                          DataCell(StatusTag(item.published ? '已发布' : '草稿')),
                          actionCell([
                            textAction('编辑', () => _editPoint(item)),
                            textAction(
                              item.published ? '下架' : '发布',
                              submitting ? () {} : () => _publishPoint(item),
                              danger: item.published,
                            ),
                          ]),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _questions() {
    return PageBody(
      children: [
        _filter(),
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '面试题（${questions.length}）',
          trailing: FilledButton.icon(
            onPressed: submitting ? null : () => _editQuestion(),
            icon: const Icon(Icons.add),
            label: const Text('新增题目'),
          ),
          child: questions.isEmpty && !loading
              ? const EmptyState(label: '暂无面试题')
              : AdminDataTable(
                  minWidth: 1180,
                  columns: const [
                    '标题',
                    '分类',
                    '知识点',
                    '难度',
                    '频率',
                    '排序',
                    '状态',
                    '操作',
                  ],
                  rows: [
                    for (final item in questions)
                      DataRow(
                        cells: [
                          DataCell(Text('${item.title}\n${item.prompt}')),
                          DataCell(Text(item.categoryId)),
                          DataCell(Text(item.pointId)),
                          DataCell(Text(item.difficulty)),
                          DataCell(Text(item.frequency)),
                          DataCell(Text('${item.sortOrder}')),
                          DataCell(StatusTag(item.published ? '已发布' : '草稿')),
                          actionCell([
                            textAction('编辑', () => _editQuestion(item)),
                            textAction(
                              item.published ? '下架' : '发布',
                              submitting ? () {} : () => _publishQuestion(item),
                              danger: item.published,
                            ),
                          ]),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 210,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: mutedText)),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _PointDialog extends StatefulWidget {
  const _PointDialog({required this.categories, required this.original});

  final List<OfferHunterCategory> categories;
  final OfferHunterPoint? original;

  @override
  State<_PointDialog> createState() => _PointDialogState();
}

class _PointDialogState extends State<_PointDialog> {
  late String? categoryId;
  late final TextEditingController title;
  late final TextEditingController summary;
  late final TextEditingController detail;
  late final TextEditingController tags;
  late final TextEditingController minutes;
  late final TextEditingController sort;
  late String difficulty;
  late bool published;

  @override
  void initState() {
    super.initState();
    final item = widget.original;
    categoryId =
        item?.categoryId ??
        (widget.categories.isEmpty ? null : widget.categories.first.categoryId);
    title = TextEditingController(text: item?.title ?? '');
    summary = TextEditingController(text: item?.summary ?? '');
    detail = TextEditingController(text: item?.detail ?? '');
    tags = TextEditingController(text: item?.tags.join(',') ?? '');
    minutes = TextEditingController(text: '${item?.estimatedMinutes ?? 10}');
    sort = TextEditingController(text: '${item?.sortOrder ?? 0}');
    difficulty = item?.difficulty ?? 'medium';
    published = item?.published ?? false;
  }

  @override
  void dispose() {
    title.dispose();
    summary.dispose();
    detail.dispose();
    tags.dispose();
    minutes.dispose();
    sort.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.original == null ? '新增知识点' : '编辑知识点'),
      content: SizedBox(
        width: 680,
        child: SingleChildScrollView(
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                decoration: const InputDecoration(labelText: '分类'),
                items: [
                  for (final item in widget.categories)
                    DropdownMenuItem(
                      value: item.categoryId,
                      child: Text(item.title),
                    ),
                ],
                onChanged: (value) => setState(() => categoryId = value),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: '标题'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: summary,
                maxLines: 2,
                decoration: const InputDecoration(labelText: '摘要'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: detail,
                minLines: 8,
                maxLines: 14,
                decoration: const InputDecoration(labelText: '正文'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tags,
                decoration: const InputDecoration(labelText: '标签（逗号分隔）'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: difficulty,
                      decoration: const InputDecoration(labelText: '难度'),
                      items: const [
                        DropdownMenuItem(value: 'easy', child: Text('easy')),
                        DropdownMenuItem(
                          value: 'medium',
                          child: Text('medium'),
                        ),
                        DropdownMenuItem(value: 'hard', child: Text('hard')),
                      ],
                      onChanged: (value) =>
                          setState(() => difficulty = value ?? difficulty),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _numberField(minutes, '学习分钟数')),
                  const SizedBox(width: 10),
                  Expanded(child: _numberField(sort, '排序')),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: published,
                title: const Text('保存后发布'),
                onChanged: (value) => setState(() => published = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            if (categoryId == null ||
                title.text.trim().isEmpty ||
                detail.text.trim().isEmpty) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('请填写分类、标题和正文')));
              return;
            }
            Navigator.of(context).pop(<String, Object?>{
              if (widget.original != null) 'pointId': widget.original!.pointId,
              'categoryId': categoryId,
              'moduleId': widget.original?.moduleId,
              'title': title.text.trim(),
              'summary': summary.text.trim(),
              'detail': detail.text.trim(),
              'tags': _tags(tags.text),
              'difficulty': difficulty,
              'estimatedMinutes': int.tryParse(minutes.text.trim()) ?? 10,
              'published': published,
              'sortOrder': int.tryParse(sort.text.trim()) ?? 0,
            });
          },
          child: const Text('保存'),
        ),
      ],
    );
  }
}

class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog({
    required this.categories,
    required this.points,
    required this.original,
  });

  final List<OfferHunterCategory> categories;
  final List<OfferHunterPoint> points;
  final OfferHunterQuestion? original;

  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  late String? categoryId;
  late String? pointId;
  late final TextEditingController title;
  late final TextEditingController prompt;
  late final TextEditingController answer;
  late final TextEditingController tags;
  late final TextEditingController sort;
  late String difficulty;
  late String frequency;
  late bool published;

  @override
  void initState() {
    super.initState();
    final item = widget.original;
    categoryId =
        item?.categoryId ??
        (widget.categories.isEmpty ? null : widget.categories.first.categoryId);
    pointId = item?.pointId.isEmpty == true ? null : item?.pointId;
    title = TextEditingController(text: item?.title ?? '');
    prompt = TextEditingController(text: item?.prompt ?? '');
    answer = TextEditingController(text: item?.answer ?? '');
    tags = TextEditingController(text: item?.tags.join(',') ?? '');
    sort = TextEditingController(text: '${item?.sortOrder ?? 0}');
    difficulty = item?.difficulty ?? 'medium';
    frequency = item?.frequency ?? 'medium';
    published = item?.published ?? false;
  }

  @override
  void dispose() {
    title.dispose();
    prompt.dispose();
    answer.dispose();
    tags.dispose();
    sort.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final availablePoints = widget.points
        .where((item) => categoryId == null || item.categoryId == categoryId)
        .toList();
    if (pointId != null &&
        !availablePoints.any((item) => item.pointId == pointId)) {
      pointId = null;
    }
    return AlertDialog(
      title: Text(widget.original == null ? '新增面试题' : '编辑面试题'),
      content: SizedBox(
        width: 680,
        child: SingleChildScrollView(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: categoryId,
                      decoration: const InputDecoration(labelText: '分类'),
                      items: [
                        for (final item in widget.categories)
                          DropdownMenuItem(
                            value: item.categoryId,
                            child: Text(item.title),
                          ),
                      ],
                      onChanged: (value) => setState(() {
                        categoryId = value;
                        pointId = null;
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: pointId,
                      decoration: const InputDecoration(labelText: '关联知识点'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('不关联')),
                        for (final item in availablePoints)
                          DropdownMenuItem(
                            value: item.pointId,
                            child: Text(item.title),
                          ),
                      ],
                      onChanged: (value) => setState(() => pointId = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: '标题'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: prompt,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(labelText: '题干'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: answer,
                minLines: 5,
                maxLines: 10,
                decoration: const InputDecoration(labelText: '标准答案'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tags,
                decoration: const InputDecoration(labelText: '标签（逗号分隔）'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _stringSelect(difficulty, '难度', const [
                      'easy',
                      'medium',
                      'hard',
                    ], (value) => difficulty = value),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _stringSelect(frequency, '频率', const [
                      'low',
                      'medium',
                      'high',
                    ], (value) => frequency = value),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _numberField(sort, '排序')),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: published,
                title: const Text('保存后发布'),
                onChanged: (value) => setState(() => published = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            if (categoryId == null ||
                title.text.trim().isEmpty ||
                prompt.text.trim().isEmpty) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('请填写分类、标题和题干')));
              return;
            }
            Navigator.of(context).pop(<String, Object?>{
              if (widget.original != null)
                'questionId': widget.original!.questionId,
              'categoryId': categoryId,
              'pointId': pointId,
              'title': title.text.trim(),
              'prompt': prompt.text.trim(),
              'answer': answer.text.trim(),
              'tags': _tags(tags.text),
              'difficulty': difficulty,
              'frequency': frequency,
              'published': published,
              'sortOrder': int.tryParse(sort.text.trim()) ?? 0,
            });
          },
          child: const Text('保存'),
        ),
      ],
    );
  }

  Widget _stringSelect(
    String value,
    String label,
    List<String> values,
    ValueChanged<String> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final item in values)
          DropdownMenuItem(value: item, child: Text(item)),
      ],
      onChanged: (value) {
        if (value != null) setState(() => onChanged(value));
      },
    );
  }
}

Widget _numberField(TextEditingController controller, String label) {
  return TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    decoration: InputDecoration(labelText: label),
  );
}

List<String> _tags(String value) => value
    .split(RegExp(r'[,，]'))
    .map((item) => item.trim())
    .where((item) => item.isNotEmpty)
    .toList();
