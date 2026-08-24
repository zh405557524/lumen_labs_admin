import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../core/formatters.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../page_helpers.dart';

class HotCasesPage extends StatefulWidget {
  const HotCasesPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<HotCasesPage> createState() => _HotCasesPageState();
}

class _HotCasesPageState extends State<HotCasesPage> {
  final caseId = TextEditingController();
  final title = TextEditingController();
  final createdFrom = TextEditingController();
  final createdTo = TextEditingController();
  final updatedFrom = TextEditingController();
  final updatedTo = TextEditingController();
  int? categoryId;
  String? status;
  bool? homeRecommended;
  String selectedCategoryCode = '';
  HotCaseOverview overview = HotCaseOverview.empty;
  List<HotCaseCategory> categories = [];
  List<HotCaseItem> cases = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    caseId.dispose();
    title.dispose();
    createdFrom.dispose();
    createdTo.dispose();
    updatedFrom.dispose();
    updatedTo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        _Header(
          onCreate: () => _openEditor(),
          onCategories: _openCategoryDrawer,
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 72) / 4;
            return Wrap(
              spacing: 24,
              runSpacing: 16,
              children: [
                _MetricCard(
                  width: width,
                  label: '全部案例',
                  value: '${overview.totalCases}',
                  icon: Icons.apps,
                  color: primaryBlue,
                ),
                _MetricCard(
                  width: width,
                  label: '已上架案例',
                  value: '${overview.publishedCases}',
                  icon: Icons.check_circle_outline,
                  color: const Color(0xFF16A34A),
                ),
                _MetricCard(
                  width: width,
                  label: '已下架案例',
                  value: '${overview.offlineCases}',
                  icon: Icons.pause_circle_outline,
                  color: const Color(0xFFF97316),
                ),
                _MetricCard(
                  width: width,
                  label: '今日新增',
                  value: '${overview.todayNewCases}',
                  icon: Icons.today_outlined,
                  color: const Color(0xFF7C3AED),
                ),
              ],
            );
          },
        ),
        FilterCard(
          title: '案例筛选',
          children: [
            FilterTextField(controller: caseId, hint: '案例ID'),
            FilterTextField(controller: title, hint: '案例标题'),
            FilterSelect<int>(
              value: categoryId,
              hint: '案例分类',
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('全部分类')),
                for (final item in categories)
                  DropdownMenuItem<int?>(
                    value: item.id,
                    child: Text(item.categoryName),
                  ),
              ],
              onChanged: (value) => setState(() => categoryId = value),
            ),
            FilterSelect<String>(
              value: status,
              hint: '展示状态',
              items: const [
                DropdownMenuItem<String?>(value: null, child: Text('全部状态')),
                DropdownMenuItem<String?>(value: 'DRAFT', child: Text('草稿')),
                DropdownMenuItem<String?>(
                  value: 'PUBLISHED',
                  child: Text('已上架'),
                ),
                DropdownMenuItem<String?>(value: 'OFFLINE', child: Text('已下架')),
              ],
              onChanged: (value) => setState(() => status = value),
            ),
            FilterSelect<bool>(
              value: homeRecommended,
              hint: '是否首页推荐',
              items: const [
                DropdownMenuItem<bool?>(value: null, child: Text('全部')),
                DropdownMenuItem<bool?>(value: true, child: Text('是')),
                DropdownMenuItem<bool?>(value: false, child: Text('否')),
              ],
              onChanged: (value) => setState(() => homeRecommended = value),
            ),
            FilterTextField(controller: createdFrom, hint: '创建开始时间'),
            FilterTextField(controller: createdTo, hint: '创建结束时间'),
            FilterTextField(controller: updatedFrom, hint: '更新开始时间'),
            FilterTextField(controller: updatedTo, hint: '更新结束时间'),
            PrimaryActionButton(
              label: '搜索',
              icon: Icons.search,
              onPressed: _loadCases,
            ),
            SecondaryActionButton(label: '重置', onPressed: _resetFilters),
          ],
        ),
        _CategoryQuickTabs(
          categories: categories,
          cases: cases,
          selected: selectedCategoryCode,
          onChanged: (value) {
            setState(() => selectedCategoryCode = value);
            _loadCases();
          },
        ),
        ShellCard(
          title: '热门案例列表',
          trailing: Text(
            '共 ${cases.length} 条',
            style: const TextStyle(
              color: mutedText,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: _tableState(),
        ),
      ],
    );
  }

  Widget _tableState() {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 42),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null) {
      return ErrorBanner(message: error!);
    }
    if (cases.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 34),
        child: Column(
          children: [
            const Text(
              '暂无热门案例',
              style: TextStyle(color: mutedText, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            PrimaryActionButton(
              label: '新增热门案例',
              icon: Icons.add,
              onPressed: () => _openEditor(),
            ),
          ],
        ),
      );
    }
    return AdminDataTable(
      minWidth: 1580,
      columns: const [
        '排序',
        '案例ID',
        '封面',
        '案例标题',
        '分类',
        '展示标签',
        '视频',
        '状态',
        '首页推荐',
        '使用次数',
        '创建时间',
        '更新时间',
        '操作',
      ],
      rows: [for (final item in cases) _row(item)],
    );
  }

  DataRow _row(HotCaseItem item) {
    return DataRow(
      cells: [
        DataCell(Text('${item.sortOrder}')),
        DataCell(Text(item.id)),
        DataCell(_CoverThumb(url: _assetUrl(item.coverUrl), size: 48)),
        DataCell(
          SizedBox(
            width: 220,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                if (item.description.isNotEmpty)
                  Text(
                    item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: mutedText, fontSize: 12),
                  ),
              ],
            ),
          ),
        ),
        DataCell(StatusTag(item.categoryName, color: primaryBlue)),
        DataCell(Text(item.displayLabel.isEmpty ? '-' : item.displayLabel)),
        DataCell(
          StatusTag(
            item.videoUrl.isEmpty ? '未配置' : '已配置',
            color: item.videoUrl.isEmpty
                ? const Color(0xFF64748B)
                : const Color(0xFF16A34A),
          ),
        ),
        tagCell(item.statusLabel),
        DataCell(
          StatusTag(
            item.homeRecommended ? '是' : '否',
            color: item.homeRecommended
                ? const Color(0xFF16A34A)
                : const Color(0xFF64748B),
          ),
        ),
        DataCell(Text('${item.usageCount}')),
        DataCell(Text(formatDateTimeText(item.createdAt))),
        DataCell(Text(formatDateTimeText(item.updatedAt))),
        actionCell([
          textAction('预览', () => _openPreview(item)),
          textAction('编辑', () => _openEditor(item: item)),
          textAction(
            item.published ? '下架' : '上架',
            () => item.published ? _offline(item) : _publish(item),
          ),
          textAction('复制', () => _copy(item)),
          textAction('删除', () => _delete(item), danger: true),
        ]),
      ],
    );
  }

  Future<void> _loadAll() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final results = await Future.wait([
        widget.repository.api.hotCaseOverview(),
        widget.repository.api.hotCaseCategories(),
      ]);
      overview = results[0] as HotCaseOverview;
      categories = results[1] as List<HotCaseCategory>;
      await _loadCases(silent: true);
    } catch (err) {
      setState(() {
        error = readableError(err);
        loading = false;
      });
    }
  }

  Future<void> _loadCases({bool silent = false}) async {
    if (!silent) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    try {
      final page = await widget.repository.api.hotCases(
        caseId: caseId.text.trim(),
        title: title.text.trim(),
        categoryId: categoryId,
        categoryCode: selectedCategoryCode,
        status: status,
        homeRecommended: homeRecommended,
        createdFrom: createdFrom.text.trim(),
        createdTo: createdTo.text.trim(),
        updatedFrom: updatedFrom.text.trim(),
        updatedTo: updatedTo.text.trim(),
      );
      setState(() {
        cases = page.items;
        loading = false;
      });
    } catch (err) {
      setState(() {
        error = readableError(err);
        loading = false;
      });
    }
  }

  void _resetFilters() {
    caseId.clear();
    title.clear();
    createdFrom.clear();
    createdTo.clear();
    updatedFrom.clear();
    updatedTo.clear();
    setState(() {
      categoryId = null;
      status = null;
      homeRecommended = null;
      selectedCategoryCode = '';
    });
    _loadCases();
  }

  Future<void> _openEditor({HotCaseItem? item}) async {
    final saved = await showRightDrawer<bool>(
      context,
      width: 620,
      child: _HotCaseEditor(
        repository: widget.repository,
        categories: categories.where((item) => item.enabled).toList(),
        item: item,
        assetUrl: _assetUrl,
      ),
    );
    if (saved == true) {
      await _loadAll();
    }
  }

  Future<void> _openPreview(HotCaseItem item) {
    return showRightDrawer<void>(
      context,
      width: 720,
      child: _PreviewDrawer(
        item: item,
        categories: categories,
        cases: cases,
        assetUrl: _assetUrl,
      ),
    );
  }

  Future<void> _openCategoryDrawer() async {
    final changed = await showRightDrawer<bool>(
      context,
      width: 560,
      child: _CategoryDrawer(
        repository: widget.repository,
        categories: categories,
      ),
    );
    if (changed == true) {
      await _loadAll();
    }
  }

  Future<void> _publish(HotCaseItem item) async {
    try {
      await widget.repository.api.hotCaseAction(
        id: item.numericId,
        action: 'publish',
      );
      await _loadAll();
    } catch (err) {
      _toast(readableError(err));
    }
  }

  Future<void> _offline(HotCaseItem item) async {
    final reason = await askReason(
      context,
      title: '确认下架',
      message: '案例ID：${item.id}\n案例标题：${item.title}\n所属分类：${item.categoryName}',
      confirmLabel: '确认下架',
    );
    if (reason == null) {
      return;
    }
    try {
      await widget.repository.api.hotCaseAction(
        id: item.numericId,
        action: 'offline',
        reason: reason,
      );
      await _loadAll();
    } catch (err) {
      _toast(readableError(err));
    }
  }

  Future<void> _delete(HotCaseItem item) async {
    final reason = await askReason(
      context,
      title: '危险操作：删除热门案例',
      message:
          '案例ID：${item.id}\n案例标题：${item.title}\n所属分类：${item.categoryName}\n删除后前台不再展示，后台保留审计记录，并清理本系统上传的封面和视频资源。',
      confirmLabel: '确认删除',
      danger: true,
    );
    if (reason == null) {
      return;
    }
    try {
      await widget.repository.api.hotCaseAction(
        id: item.numericId,
        action: 'delete',
        reason: reason,
      );
      await _loadAll();
    } catch (err) {
      _toast(readableError(err));
    }
  }

  Future<void> _copy(HotCaseItem item) async {
    try {
      await widget.repository.api.hotCaseAction(
        id: item.numericId,
        action: 'copy',
      );
      await _loadAll();
    } catch (err) {
      _toast(readableError(err));
    }
  }

  String _assetUrl(String url) {
    final value = url.trim();
    if (value.isEmpty || value.startsWith('http')) {
      return value;
    }
    if (!value.startsWith('/')) {
      return value;
    }
    final uri = Uri.tryParse(widget.repository.api.baseUrl.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return value;
    }
    final port = uri.hasPort ? ':${uri.port}' : '';
    return '${uri.scheme}://${uri.host}$port$value';
  }

  void _toast(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onCreate, required this.onCategories});

  final VoidCallback onCreate;
  final VoidCallback onCategories;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '热门案例管理',
                style: TextStyle(
                  color: inkColor,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '管理 App 首页热门案例内容，支持分类展示、排序、上下架和封面预览',
                style: TextStyle(color: mutedText, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        SecondaryActionButton(
          label: '分类管理',
          icon: Icons.tune,
          onPressed: onCategories,
        ),
        const SizedBox(width: 12),
        PrimaryActionButton(
          label: '新增热门案例',
          icon: Icons.add,
          onPressed: onCreate,
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width < 220 ? 220 : width,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: mutedText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      value,
                      style: const TextStyle(
                        color: inkColor,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryQuickTabs extends StatelessWidget {
  const _CategoryQuickTabs({
    required this.categories,
    required this.cases,
    required this.selected,
    required this.onChanged,
  });

  final List<HotCaseCategory> categories;
  final List<HotCaseItem> cases;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('', '全部', cases.length),
      for (final item in categories)
        (
          item.categoryCode,
          item.categoryName,
          cases
              .where((caseItem) => caseItem.categoryCode == item.categoryCode)
              .length,
        ),
    ];
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final item in items)
          ChoiceChip(
            label: Text('${item.$2} ${item.$3}'),
            selected: selected == item.$1,
            onSelected: (_) => onChanged(item.$1),
            selectedColor: primaryBlue,
            labelStyle: TextStyle(
              color: selected == item.$1 ? Colors.white : inkColor,
              fontWeight: FontWeight.w900,
            ),
          ),
      ],
    );
  }
}

class _CoverThumb extends StatelessWidget {
  const _CoverThumb({required this.url, this.size = 64});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: url.isEmpty
          ? const Icon(Icons.image_outlined, color: primaryBlue)
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined, color: mutedText),
            ),
    );
  }
}

class _HotCaseEditor extends StatefulWidget {
  const _HotCaseEditor({
    required this.repository,
    required this.categories,
    required this.assetUrl,
    this.item,
  });

  final AdminRepository repository;
  final List<HotCaseCategory> categories;
  final HotCaseItem? item;
  final String Function(String url) assetUrl;

  @override
  State<_HotCaseEditor> createState() => _HotCaseEditorState();
}

class _HotCaseEditorState extends State<_HotCaseEditor> {
  late final TextEditingController title;
  late final TextEditingController description;
  late final TextEditingController relatedWorkId;
  late final TextEditingController relatedTemplateId;
  late final TextEditingController coverUrl;
  late final TextEditingController videoUrl;
  late final TextEditingController styleName;
  late final TextEditingController styleApplicableText;
  late final TextEditingController styleExplanationText;
  late final TextEditingController displayLabel;
  late final TextEditingController sortOrder;
  late final TextEditingController scheduledPublishAt;
  late final TextEditingController remark;
  int? categoryId;
  bool homeRecommended = false;
  String status = 'DRAFT';
  bool saving = false;
  bool uploading = false;
  bool uploadingVideo = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    title = TextEditingController(text: item?.title ?? '');
    description = TextEditingController(text: item?.description ?? '');
    relatedWorkId = TextEditingController(
      text: item?.relatedWorkId?.toString() ?? '',
    );
    relatedTemplateId = TextEditingController(
      text: item?.relatedTemplateId ?? '',
    );
    coverUrl = TextEditingController(text: item?.coverUrl ?? '');
    videoUrl = TextEditingController(text: item?.videoUrl ?? '');
    styleName = TextEditingController(text: item?.styleName ?? '');
    styleApplicableText = TextEditingController(
      text: item?.styleApplicableText ?? '',
    );
    styleExplanationText = TextEditingController(
      text: item?.styleExplanationText ?? '',
    );
    displayLabel = TextEditingController(text: item?.displayLabel ?? '');
    sortOrder = TextEditingController(text: '${item?.sortOrder ?? 0}');
    scheduledPublishAt = TextEditingController(
      text: item?.scheduledPublishAt ?? '',
    );
    remark = TextEditingController(text: item?.remark ?? '');
    categoryId =
        item?.categoryId ??
        (widget.categories.isEmpty ? null : widget.categories.first.id);
    homeRecommended = item?.homeRecommended ?? false;
    status = item?.status ?? 'DRAFT';
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    relatedWorkId.dispose();
    relatedTemplateId.dispose();
    coverUrl.dispose();
    videoUrl.dispose();
    styleName.dispose();
    styleApplicableText.dispose();
    styleExplanationText.dispose();
    displayLabel.dispose();
    sortOrder.dispose();
    scheduledPublishAt.dispose();
    remark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DrawerScaffold(
      title: widget.item == null ? '新增热门案例' : '编辑热门案例',
      subtitle: '维护 App 首页双列卡片展示内容',
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: saving ? null : () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          const SizedBox(width: 10),
          OutlinedButton(
            onPressed: saving ? null : () => _save('DRAFT'),
            child: const Text('保存草稿'),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: saving ? null : () => _save('PUBLISHED'),
            child: Text(saving ? '保存中...' : '保存并上架'),
          ),
        ],
      ),
      children: [
        DetailSection(
          title: '基础信息',
          children: [
            _field(title, '案例标题'),
            _field(description, '案例描述', maxLines: 3),
            _field(relatedWorkId, '关联作品ID', keyboardType: TextInputType.number),
            _field(relatedTemplateId, '关联模板ID'),
          ],
        ),
        DetailSection(
          title: '封面与展示',
          children: [
            Row(
              children: [
                Expanded(child: _field(coverUrl, '案例封面 URL')),
                const SizedBox(width: 10),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: uploading ? null : _pickAndUpload,
                    icon: const Icon(Icons.upload_file),
                    label: Text(uploading ? '上传中...' : '上传封面'),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(child: _field(videoUrl, '视频地址 URL')),
                const SizedBox(width: 10),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: uploadingVideo ? null : _pickAndUploadVideo,
                    icon: const Icon(Icons.video_file_outlined),
                    label: Text(uploadingVideo ? '上传中...' : '上传视频'),
                  ),
                ),
              ],
            ),
            _field(displayLabel, '展示标签'),
            _field(styleName, '解说风格名称，如：快剪快讲'),
            _field(styleApplicableText, '适用说明', maxLines: 2),
            _field(styleExplanationText, '解释说明', maxLines: 3),
            const SizedBox(height: 12),
            _AppCaseCardPreview(
              coverUrl: widget.assetUrl(coverUrl.text),
              title: title.text,
              label: displayLabel.text,
            ),
          ],
        ),
        DetailSection(
          title: '分类与排序',
          children: [
            DropdownButtonFormField<int>(
              initialValue: categoryId,
              decoration: const InputDecoration(hintText: '案例分类'),
              items: [
                for (final item in widget.categories)
                  DropdownMenuItem<int>(
                    value: item.id,
                    child: Text(item.categoryName),
                  ),
              ],
              onChanged: (value) => setState(() => categoryId = value),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                '是否加入热门',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              value: homeRecommended,
              onChanged: (value) => setState(() => homeRecommended = value),
            ),
            _field(sortOrder, '排序值', keyboardType: TextInputType.number),
          ],
        ),
        DetailSection(
          title: '状态设置',
          children: [
            DropdownButtonFormField<String>(
              initialValue: status,
              decoration: const InputDecoration(hintText: '展示状态'),
              items: const [
                DropdownMenuItem(value: 'DRAFT', child: Text('草稿')),
                DropdownMenuItem(value: 'PUBLISHED', child: Text('已上架')),
                DropdownMenuItem(value: 'OFFLINE', child: Text('已下架')),
              ],
              onChanged: (value) => setState(() => status = value ?? 'DRAFT'),
            ),
            const SizedBox(height: 12),
            _field(scheduledPublishAt, '定时上架时间（可空，格式 2026-05-29T10:00:00）'),
            _field(remark, '备注', maxLines: 3),
          ],
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String hint, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(hintText: hint),
      ),
    );
  }

  Future<void> _pickAndUpload() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final file = picked?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) {
      return;
    }
    setState(() => uploading = true);
    try {
      final result = await widget.repository.api.uploadHotCaseCover(
        bytes: bytes,
        filename: file.name,
      );
      setState(() => coverUrl.text = result.coverUrl);
    } catch (err) {
      _toast(readableError(err));
    } finally {
      if (mounted) {
        setState(() => uploading = false);
      }
    }
  }

  Future<void> _pickAndUploadVideo() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.video,
      withData: true,
    );
    final file = picked?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) {
      return;
    }
    setState(() => uploadingVideo = true);
    try {
      final result = await widget.repository.api.uploadHotCaseVideo(
        bytes: bytes,
        filename: file.name,
      );
      setState(() => videoUrl.text = result.videoUrl);
    } catch (err) {
      _toast(readableError(err));
    } finally {
      if (mounted) {
        setState(() => uploadingVideo = false);
      }
    }
  }

  Future<void> _save(String nextStatus) async {
    if (title.text.trim().isEmpty || categoryId == null) {
      _toast('请填写标题并选择分类');
      return;
    }
    setState(() => saving = true);
    final payload = <String, Object?>{
      'title': title.text.trim(),
      'description': description.text.trim(),
      'categoryId': categoryId,
      'displayLabel': displayLabel.text.trim(),
      'coverUrl': coverUrl.text.trim(),
      'videoUrl': videoUrl.text.trim(),
      'styleName': styleName.text.trim(),
      'styleApplicableText': styleApplicableText.text.trim(),
      'styleExplanationText': styleExplanationText.text.trim(),
      'relatedWorkId': int.tryParse(relatedWorkId.text.trim()),
      'relatedTemplateId': relatedTemplateId.text.trim(),
      'homeRecommended': homeRecommended,
      'sortOrder': int.tryParse(sortOrder.text.trim()) ?? 0,
      'status': nextStatus,
      if (scheduledPublishAt.text.trim().isNotEmpty)
        'scheduledPublishAt': scheduledPublishAt.text.trim(),
      'remark': remark.text.trim(),
    };
    try {
      await widget.repository.api.saveHotCase(
        id: widget.item?.numericId,
        payload: payload,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (err) {
      _toast(readableError(err));
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _AppCaseCardPreview extends StatelessWidget {
  const _AppCaseCardPreview({
    required this.coverUrl,
    required this.title,
    required this.label,
    this.highlight = false,
  });

  final String coverUrl;
  final String title;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      height: 250,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight ? primaryBlue : Colors.transparent,
          width: highlight ? 3 : 0,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (coverUrl.isEmpty)
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF26394D), Color(0xFF0F151D)],
                ),
              ),
              child: const Icon(
                Icons.image_outlined,
                color: Colors.white54,
                size: 42,
              ),
            )
          else
            Image.network(
              coverUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  Container(color: const Color(0xFF111827)),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.18),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.68),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 10,
            top: 10,
            child: Row(
              children: [
                const Icon(
                  Icons.filter_center_focus,
                  color: Colors.white,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  label.isEmpty ? '展示标签' : label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Text(
              title.isEmpty ? '案例标题' : title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewDrawer extends StatelessWidget {
  const _PreviewDrawer({
    required this.item,
    required this.categories,
    required this.cases,
    required this.assetUrl,
  });

  final HotCaseItem item;
  final List<HotCaseCategory> categories;
  final List<HotCaseItem> cases;
  final String Function(String url) assetUrl;

  @override
  Widget build(BuildContext context) {
    final previewCases = [
      item,
      ...cases.where((caseItem) => caseItem.id != item.id).take(3),
    ];
    return DrawerScaffold(
      title: 'App 展示预览',
      subtitle: '模拟 App 首页热门案例模块',
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 330,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  const Text(
                    '热门案例',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final category in categories.where(
                          (item) => item.enabled,
                        ))
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: StatusTag(
                              category.categoryName,
                              color: category.id == item.categoryId
                                  ? const Color(0xFF84CC16)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final caseItem in previewCases)
                        SizedBox(
                          width: 135,
                          child: _AppCaseCardPreview(
                            coverUrl: assetUrl(caseItem.coverUrl),
                            title: caseItem.title,
                            label: caseItem.displayLabel,
                            highlight: caseItem.id == item.id,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: DetailSection(
                title: '案例信息',
                children: [
                  DetailRow('案例ID', item.id),
                  DetailRow('标题', item.title),
                  DetailRow('分类', item.categoryName),
                  DetailRow(
                    '视频地址',
                    item.videoUrl.isEmpty ? '未配置' : item.videoUrl,
                  ),
                  DetailRow(
                    '解说风格',
                    item.styleName.isEmpty ? '-' : item.styleName,
                  ),
                  DetailRow(
                    '适用说明',
                    item.styleApplicableText.isEmpty
                        ? '-'
                        : item.styleApplicableText,
                  ),
                  DetailRow('状态', item.statusLabel),
                  DetailRow('排序', '${item.sortOrder}'),
                  DetailRow('首页推荐', item.homeRecommended ? '是' : '否'),
                  DetailRow('创建时间', formatDateTimeText(item.createdAt)),
                  DetailRow('更新时间', formatDateTimeText(item.updatedAt)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CategoryDrawer extends StatefulWidget {
  const _CategoryDrawer({required this.repository, required this.categories});

  final AdminRepository repository;
  final List<HotCaseCategory> categories;

  @override
  State<_CategoryDrawer> createState() => _CategoryDrawerState();
}

class _CategoryDrawerState extends State<_CategoryDrawer> {
  late List<HotCaseCategory> categories;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    categories = [...widget.categories];
  }

  @override
  Widget build(BuildContext context) {
    return DrawerScaffold(
      title: '分类管理',
      subtitle: '维护 App 首页热门案例 Tab 名称、排序和启用状态',
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('关闭'),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: saving ? null : () => _editCategory(),
            icon: const Icon(Icons.add),
            label: const Text('新增分类'),
          ),
        ],
      ),
      children: [
        for (final item in categories)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text(
                item.categoryName,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              subtitle: Text('${item.categoryCode} · 排序 ${item.sortOrder}'),
              leading: Icon(
                item.hotTab ? Icons.local_fire_department : Icons.label_outline,
                color: item.hotTab ? const Color(0xFFF97316) : primaryBlue,
              ),
              trailing: Wrap(
                spacing: 8,
                children: [
                  StatusTag(
                    item.enabled ? '启用' : '停用',
                    color: item.enabled
                        ? const Color(0xFF16A34A)
                        : const Color(0xFF64748B),
                  ),
                  TextButton(
                    onPressed: () => _editCategory(item),
                    child: const Text('编辑'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _editCategory([HotCaseCategory? item]) async {
    final name = TextEditingController(text: item?.categoryName ?? '');
    final code = TextEditingController(text: item?.categoryCode ?? '');
    final sort = TextEditingController(
      text: '${item?.sortOrder ?? categories.length + 1}',
    );
    var status = item?.status ?? 'ACTIVE';
    var hotTab = item?.hotTab ?? false;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(item == null ? '新增分类' : '编辑分类'),
              content: SizedBox(
                width: 460,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: name,
                      decoration: const InputDecoration(hintText: '分类名称'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: code,
                      enabled: item == null,
                      decoration: const InputDecoration(hintText: '分类编码，可空'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: sort,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(hintText: '排序'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: const InputDecoration(hintText: '状态'),
                      items: const [
                        DropdownMenuItem(value: 'ACTIVE', child: Text('启用')),
                        DropdownMenuItem(value: 'DISABLED', child: Text('停用')),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => status = value ?? 'ACTIVE'),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('作为热门推荐 Tab'),
                      value: hotTab,
                      onChanged: (value) =>
                          setDialogState(() => hotTab = value),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('保存'),
                ),
              ],
            );
          },
        );
      },
    );
    if (saved != true) {
      name.dispose();
      code.dispose();
      sort.dispose();
      return;
    }
    final categoryName = name.text.trim();
    final categoryCode = code.text.trim();
    final sortOrder = int.tryParse(sort.text.trim());
    name.dispose();
    code.dispose();
    sort.dispose();
    setState(() => saving = true);
    try {
      if (item == null) {
        await widget.repository.api.createHotCaseCategory(
          name: categoryName,
          code: categoryCode,
          sortOrder: sortOrder,
          status: status,
          hotTab: hotTab,
        );
      } else {
        await widget.repository.api.updateHotCaseCategory(
          id: item.id,
          name: categoryName,
          sortOrder: sortOrder ?? item.sortOrder,
          status: status,
          hotTab: hotTab,
        );
      }
      final fresh = await widget.repository.api.hotCaseCategories();
      setState(() => categories = fresh);
    } catch (err) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(readableError(err))));
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }
}

String formatDateTimeText(String? value) {
  final parsed = value == null ? null : DateTime.tryParse(value);
  return parsed == null ? '-' : formatDate(parsed);
}
