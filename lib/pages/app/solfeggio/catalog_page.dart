import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../../models/solfeggio_score_models.dart';
import '../../page_helpers.dart';
import 'score_editor_page.dart';
import 'soundfont_panel.dart';

class SolfeggioCatalogPage extends StatefulWidget {
  const SolfeggioCatalogPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<SolfeggioCatalogPage> createState() => _SolfeggioCatalogPageState();
}

class _SolfeggioCatalogPageState extends State<SolfeggioCatalogPage> {
  final keywordController = TextEditingController();
  PageResult<SolfeggioAdminSong>? result;
  SolfeggioCatalogSummary? summary;
  SolfeggioAdminSong? editingSong;
  SolfeggioAdminArrangement? editingArrangement;
  String? difficulty;
  int? level;
  String? onlineStatus;
  String? copyrightStatus;
  String? error;
  int page = 1;
  int pageSize = 10;
  bool loading = true;
  bool submitting = false;
  int selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    keywordController.dispose();
    super.dispose();
  }

  Future<void> _load({int? targetPage}) async {
    setState(() {
      loading = true;
      error = null;
      page = targetPage ?? page;
    });
    try {
      final values = await Future.wait<Object>([
        widget.repository.api.solfeggioSongs(
          page: page,
          pageSize: pageSize,
          keyword: keywordController.text.trim(),
          difficulty: difficulty,
          level: level,
          onlineStatus: onlineStatus,
          copyrightStatus: copyrightStatus,
        ),
        widget.repository.api.solfeggioCatalogSummary(),
      ]);
      if (!mounted) return;
      setState(() {
        result = values[0] as PageResult<SolfeggioAdminSong>;
        summary = values[1] as SolfeggioCatalogSummary;
      });
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _newSong() async {
    final song = await _songDialog(context);
    if (song == null) return;
    await _run(() async {
      final saved = await widget.repository.saveSolfeggioSong(song);
      await _load(targetPage: 1);
      if (mounted) await _openEditorForSong(saved);
    }, '曲目已创建');
  }

  Future<void> _editSong(SolfeggioAdminSong song) async {
    final changed = await _songDialog(context, song: song);
    if (changed == null) return;
    await _run(() async {
      await widget.repository.saveSolfeggioSong(changed);
      await _load();
    }, '曲目信息已更新');
  }

  Future<void> _seed() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('初始化默认曲库'),
        content: const Text('服务端会按幂等规则补齐默认曲目，不会覆盖已有数据。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('确认初始化'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(() async {
      await widget.repository.seedSolfeggioDefaultCatalog();
      await _load(targetPage: 1);
    }, '默认曲库已初始化');
  }

  Future<void> _openEditorForSong(
    SolfeggioAdminSong song, {
    SolfeggioAdminArrangement? arrangement,
    bool createNew = false,
  }) async {
    if (song.id == null) return;
    setState(() => loading = true);
    try {
      final items = arrangement == null
          ? await widget.repository.loadSolfeggioArrangements(
              song.id!,
              force: true,
            )
          : <SolfeggioAdminArrangement>[arrangement];
      final target =
          arrangement ??
          (!createNew && items.isNotEmpty
              ? items.first
              : SolfeggioAdminArrangement(
                  songId: song.id!,
                  arrangementKey: '',
                  title: '${song.title}（初级）',
                  mode: 'PIANO',
                  staffType: 'GRAND',
                  keySignature: 'C',
                  timeSignature: '4/4',
                  bpm: 100,
                  phoneModeAvailable: true,
                  pianoModeAvailable: true,
                  status: 'DRAFT',
                  sheetJson: SolfeggioScoreDocument.empty(
                    title: '${song.title}（初级）',
                  ).toJson(),
                ));
      if (!mounted) return;
      setState(() {
        editingSong = song;
        editingArrangement = target;
      });
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _openDetail(SolfeggioAdminSong song) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    await showRightDrawer<void>(
      context,
      width: 420,
      child: _SongDetailDrawer(
        repository: widget.repository,
        song: song,
        onEdit: () {
          navigator.pop();
          _editSong(song);
        },
        onManageArrangement: (arrangement, {required createNew}) {
          navigator.pop();
          _openEditorForSong(
            song,
            arrangement: arrangement,
            createNew: createNew,
          );
        },
        onChanged: () => _load(),
      ),
    );
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    if (submitting) return;
    setState(() {
      submitting = true;
      error = null;
    });
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(success)));
    } catch (value) {
      if (mounted) {
        setState(() => error = readableError(value));
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(readableError(value))));
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (editingSong != null && editingArrangement != null) {
      return SolfeggioScoreEditorPage(
        repository: widget.repository,
        song: editingSong!,
        arrangement: editingArrangement!,
        onClose: () => setState(() {
          editingSong = null;
          editingArrangement = null;
        }),
        onSaved: (value) => setState(() => editingArrangement = value),
      );
    }
    if (selectedTab == 2) {
      return PageBody(
        children: [
          const AdminPageHeader(
            title: '内容与资源 / 钢琴音色',
            subtitle: '上传至私有 OSS、等待服务端校验，并发布或回滚历史音色版本。',
          ),
          SegmentedTabs(
            tabs: const ['曲库', '谱面', '钢琴音色'],
            selected: selectedTab,
            onChanged: (value) {
              if (value == 1) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('请从曲目行或详情侧栏进入谱面管理')),
                );
                return;
              }
              setState(() => selectedTab = value);
            },
          ),
          PianoSoundfontPanel(repository: widget.repository),
        ],
      );
    }
    return PageBody(
      children: [
        AdminPageHeader(
          title: '内容与资源 / 钢琴视奏曲库',
          subtitle: '管理曲目信息、谱面、发布状态与版权可发布性。',
          actions: [
            FilledButton.icon(
              onPressed: submitting ? null : _newSong,
              icon: const Icon(Icons.add),
              label: const Text('新增曲目'),
            ),
            OutlinedButton.icon(
              onPressed: submitting ? null : _seed,
              icon: const Icon(Icons.auto_fix_high_outlined),
              label: const Text('初始化默认曲库'),
            ),
          ],
        ),
        SegmentedTabs(
          tabs: const ['曲库', '谱面', '钢琴音色'],
          selected: selectedTab,
          onChanged: (value) {
            if (value == 1) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('请从曲目行或详情侧栏进入谱面管理')));
              return;
            }
            setState(() => selectedTab = value);
          },
        ),
        ShellCard(
          title: '筛选条件',
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              FilterTextField(
                controller: keywordController,
                hint: '输入曲目标题、作曲者或 songKey',
                width: 300,
              ),
              _filter<String>(
                value: difficulty,
                hint: '全部难度',
                values: const ['EASY', 'MEDIUM', 'HARD'],
                label: _difficulty,
                onChanged: (value) => setState(() => difficulty = value),
              ),
              _filter<int>(
                value: level,
                hint: '全部等级',
                values: const [1, 2, 3, 4, 5],
                label: (value) => '等级 $value',
                onChanged: (value) => setState(() => level = value),
              ),
              _filter<String>(
                value: onlineStatus,
                hint: '全部发布状态',
                values: const ['PUBLISHED', 'DRAFT', 'OFFLINE'],
                label: _online,
                onChanged: (value) => setState(() => onlineStatus = value),
                width: 170,
              ),
              _filter<String>(
                value: copyrightStatus,
                hint: '全部版权状态',
                values: const [
                  'PUBLIC_DOMAIN',
                  'SELF_OWNED',
                  'LICENSED',
                  'PENDING',
                  'RESTRICTED',
                ],
                label: _copyright,
                onChanged: (value) => setState(() => copyrightStatus = value),
                width: 170,
              ),
              PrimaryActionButton(
                label: '查询',
                icon: Icons.search,
                onPressed: loading ? null : () => _load(targetPage: 1),
              ),
              SecondaryActionButton(
                label: '重置',
                onPressed: loading
                    ? null
                    : () {
                        keywordController.clear();
                        setState(() {
                          difficulty = null;
                          level = null;
                          onlineStatus = null;
                          copyrightStatus = null;
                        });
                        _load(targetPage: 1);
                      },
              ),
            ],
          ),
        ),
        if (error != null) ErrorBanner(message: error!),
        if (summary != null) _summaryCards(summary!),
        ShellCard(
          title: '曲目列表（共 ${result?.total ?? 0} 条）',
          trailing: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : IconButton(
                  tooltip: '刷新',
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                ),
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
          child: (result?.items.isEmpty ?? true) && !loading
              ? const EmptyState(label: '没有符合条件的曲目')
              : Column(
                  children: [
                    AdminDataTable(
                      minWidth: 1080,
                      columns: const [
                        'ID',
                        '标题',
                        '作曲者',
                        '难度',
                        '等级',
                        '解锁等级',
                        '版权状态',
                        '发布状态',
                        '排序',
                        '更新时间',
                        '操作',
                      ],
                      rows: [
                        for (final song in result?.items ?? const [])
                          DataRow(
                            selected: false,
                            onSelectChanged: (_) => _openDetail(song),
                            cells: [
                              DataCell(Text('${song.id ?? '-'}')),
                              DataCell(
                                Text(
                                  song.title,
                                  style: const TextStyle(
                                    color: primaryBlue,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  song.composer.isEmpty ? '-' : song.composer,
                                ),
                              ),
                              DataCell(StatusTag(_difficulty(song.difficulty))),
                              DataCell(Text('${song.level}')),
                              DataCell(Text('${song.requiredLevel}')),
                              DataCell(
                                StatusTag(_copyright(song.copyrightStatus)),
                              ),
                              DataCell(StatusTag(_online(song.onlineStatus))),
                              DataCell(Text('${song.sortOrder}')),
                              DataCell(Text(_short(song.updatedAt))),
                              actionCell([
                                textAction('详情', () => _openDetail(song)),
                                textAction('编辑', () => _editSong(song)),
                                textAction(
                                  '管理谱面',
                                  () => _openEditorForSong(song),
                                ),
                              ]),
                            ],
                          ),
                      ],
                    ),
                    _CatalogPager(
                      page: page,
                      pageSize: pageSize,
                      total: result?.total ?? 0,
                      busy: loading,
                      onPage: (value) => _load(targetPage: value),
                      onPageSize: (value) {
                        setState(() => pageSize = value);
                        _load(targetPage: 1);
                      },
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _summaryCards(SolfeggioCatalogSummary value) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final columns = constraints.maxWidth >= 900 ? 4 : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SummaryMetricCard(
              width: width,
              label: '曲目总数',
              value: '${value.totalSongs}',
              icon: Icons.music_note,
            ),
            SummaryMetricCard(
              width: width,
              label: '已发布',
              value: '${value.publishedSongs}',
              icon: Icons.check_circle_outline,
              accent: const Color(0xFF079455),
            ),
            SummaryMetricCard(
              width: width,
              label: '版权异常',
              value: '${value.copyrightIssues}',
              icon: Icons.warning_amber_rounded,
              accent: const Color(0xFFF79009),
            ),
            SummaryMetricCard(
              width: width,
              label: '待完善谱面',
              value: '${value.incompleteSongs}',
              icon: Icons.description_outlined,
              accent: const Color(0xFF7F56D9),
            ),
          ],
        );
      },
    );
  }

  Widget _filter<T>({
    required T? value,
    required String hint,
    required List<T> values,
    required String Function(T) label,
    required ValueChanged<T?> onChanged,
    double width = 145,
  }) {
    return FilterSelect<T>(
      value: value,
      hint: hint,
      width: width,
      items: [
        DropdownMenuItem(value: null, child: Text(hint)),
        for (final item in values)
          DropdownMenuItem(value: item, child: Text(label(item))),
      ],
      onChanged: onChanged,
    );
  }
}

class _SongDetailDrawer extends StatefulWidget {
  const _SongDetailDrawer({
    required this.repository,
    required this.song,
    required this.onEdit,
    required this.onManageArrangement,
    required this.onChanged,
  });

  final AdminRepository repository;
  final SolfeggioAdminSong song;
  final VoidCallback onEdit;
  final void Function(
    SolfeggioAdminArrangement? arrangement, {
    required bool createNew,
  })
  onManageArrangement;
  final VoidCallback onChanged;

  @override
  State<_SongDetailDrawer> createState() => _SongDetailDrawerState();
}

class _SongDetailDrawerState extends State<_SongDetailDrawer> {
  List<SolfeggioAdminArrangement> arrangements = [];
  SolfeggioPublishCheck? check;
  String? error;
  bool loading = true;
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.song.id == null) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final values = await Future.wait<Object>([
        widget.repository.loadSolfeggioArrangements(
          widget.song.id!,
          force: true,
        ),
        widget.repository.api.solfeggioSongPublishCheck(widget.song.id!),
      ]);
      if (!mounted) return;
      setState(() {
        arrangements = values[0] as List<SolfeggioAdminArrangement>;
        check = values[1] as SolfeggioPublishCheck;
      });
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _togglePublish() async {
    if (widget.song.id == null || submitting) return;
    if (!widget.song.published && check?.valid != true) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('发布检查未通过，请先处理错误项')));
      return;
    }
    setState(() => submitting = true);
    try {
      await widget.repository.publishSolfeggioSong(
        widget.song,
        published: !widget.song.published,
      );
      widget.onChanged();
      if (mounted) Navigator.of(context).pop();
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 10, 14),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    '曲目信息',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 108,
                  height: 108,
                  decoration: BoxDecoration(
                    color: softBlue,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: widget.song.coverUrl.isNotEmpty
                      ? Image.network(
                          widget.song.coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.piano,
                            color: primaryBlue,
                            size: 44,
                          ),
                        )
                      : const Icon(Icons.piano, color: primaryBlue, size: 44),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.song.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.song.composer,
                        style: const TextStyle(color: mutedText),
                      ),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 7,
                        children: [
                          StatusTag(_difficulty(widget.song.difficulty)),
                          StatusTag('等级 ${widget.song.level}'),
                          StatusTag(_online(widget.song.onlineStatus)),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Text(
                        'ID: ${widget.song.id}  ·  排序: ${widget.song.sortOrder}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const TabBar(
            tabs: [
              Tab(text: '基本信息'),
              Tab(text: '发布检查'),
              Tab(text: '关联谱面'),
            ],
          ),
          const Divider(height: 1),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null && check == null
                ? Padding(
                    padding: const EdgeInsets.all(18),
                    child: ErrorBanner(message: error!),
                  )
                : TabBarView(children: [_basic(), _checks(), _arrangements()]),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onEdit,
                    child: const Text('编辑'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => widget.onManageArrangement(
                      arrangements.isEmpty ? null : arrangements.first,
                      createNew: arrangements.isEmpty,
                    ),
                    child: const Text('管理谱面'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: submitting ? null : _togglePublish,
                    child: Text(widget.song.published ? '下架' : '发布'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _basic() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        DetailRow('标题', widget.song.title),
        DetailRow(
          '作曲者',
          widget.song.composer.isEmpty ? '-' : widget.song.composer,
        ),
        DetailRow('songKey', widget.song.songKey),
        DetailRow('难度', _difficulty(widget.song.difficulty)),
        DetailRow('等级', '${widget.song.level}'),
        DetailRow('解锁等级（配置）', '${widget.song.requiredLevel}'),
        DetailRow('和弦阶段（配置）', '${widget.song.requiredChordStage}'),
        DetailRow('练习权限（配置）', widget.song.accessTier == 'FREE' ? '免费' : '会员'),
        DetailRow('版权状态', _copyright(widget.song.copyrightStatus)),
        DetailRow(
          '版权来源',
          widget.song.copyrightSource.isEmpty
              ? '-'
              : widget.song.copyrightSource,
        ),
        DetailRow('发布状态', _online(widget.song.onlineStatus)),
        DetailRow('更新时间', _short(widget.song.updatedAt)),
      ],
    );
  }

  Widget _checks() {
    final value = check;
    if (value == null) return const EmptyState(label: '暂无校验结果');
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        StatusTag(
          value.valid ? '发布检查通过' : '${value.errors} 项错误',
          color: value.valid
              ? const Color(0xFF079455)
              : const Color(0xFFD92D20),
        ),
        const SizedBox(height: 12),
        for (final item in value.checks)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              item.severity == 'ERROR'
                  ? Icons.error
                  : item.severity == 'WARNING'
                  ? Icons.warning_amber_rounded
                  : Icons.check_circle,
              color: item.severity == 'ERROR'
                  ? const Color(0xFFD92D20)
                  : item.severity == 'WARNING'
                  ? const Color(0xFFF79009)
                  : const Color(0xFF079455),
            ),
            title: Text(item.label),
            subtitle: Text(item.message),
          ),
      ],
    );
  }

  Widget _arrangements() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => widget.onManageArrangement(null, createNew: true),
            icon: const Icon(Icons.add),
            label: const Text('新增谱面'),
          ),
        ),
        if (arrangements.isEmpty)
          const EmptyState(label: '暂无关联谱面')
        else
          for (final item in arrangements)
            Card(
              margin: const EdgeInsets.only(bottom: 9),
              child: ListTile(
                title: Text(
                  item.title.isEmpty ? item.arrangementKey : item.title,
                ),
                subtitle: Text(
                  '${item.mode} · ${item.timeSignature} · ${item.bpm} BPM',
                ),
                trailing: StatusTag(_online(item.status)),
                onTap: () => widget.onManageArrangement(item, createNew: false),
              ),
            ),
      ],
    );
  }
}

class _CatalogPager extends StatelessWidget {
  const _CatalogPager({
    required this.page,
    required this.pageSize,
    required this.total,
    required this.busy,
    required this.onPage,
    required this.onPageSize,
  });

  final int page;
  final int pageSize;
  final int total;
  final bool busy;
  final ValueChanged<int> onPage;
  final ValueChanged<int> onPageSize;

  @override
  Widget build(BuildContext context) {
    final pages = total == 0 ? 1 : (total / pageSize).ceil();
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 2),
      child: Row(
        children: [
          Text(
            '每页 $pageSize 条，共 $total 条',
            style: const TextStyle(color: mutedText),
          ),
          const Spacer(),
          DropdownButton<int>(
            value: pageSize,
            items: const [10, 20, 50]
                .map(
                  (value) =>
                      DropdownMenuItem(value: value, child: Text('$value 条/页')),
                )
                .toList(),
            onChanged: busy
                ? null
                : (value) => value == null ? null : onPageSize(value),
          ),
          IconButton(
            onPressed: busy || page <= 1 ? null : () => onPage(page - 1),
            icon: const Icon(Icons.chevron_left),
          ),
          Text(
            '$page / $pages',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          IconButton(
            onPressed: busy || page >= pages ? null : () => onPage(page + 1),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

Future<SolfeggioAdminSong?> _songDialog(
  BuildContext context, {
  SolfeggioAdminSong? song,
}) {
  final title = TextEditingController(text: song?.title ?? '');
  final composer = TextEditingController(text: song?.composer ?? '');
  final songKey = TextEditingController(text: song?.songKey ?? '');
  final cover = TextEditingController(text: song?.coverUrl ?? '');
  final copyrightSource = TextEditingController(
    text: song?.copyrightSource ?? '',
  );
  final sortOrder = TextEditingController(text: '${song?.sortOrder ?? 0}');
  var difficulty = song?.difficulty ?? 'EASY';
  var level = song?.level ?? 1;
  var copyright = song?.copyrightStatus ?? 'PUBLIC_DOMAIN';
  return showDialog<SolfeggioAdminSong>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(song == null ? '新增曲目' : '编辑曲目'),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _dialogField(title, '标题', width: 290),
                _dialogField(composer, '作曲者', width: 290),
                _dialogField(songKey, 'songKey', width: 290),
                _dialogField(cover, '封面 URL', width: 290),
                _dialogSelect('难度', difficulty, const [
                  'EASY',
                  'MEDIUM',
                  'HARD',
                ], (value) => setState(() => difficulty = value)),
                _dialogSelect<int>('等级', level, const [
                  1,
                  2,
                  3,
                  4,
                  5,
                ], (value) => setState(() => level = value)),
                SizedBox(
                  width: 290,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: '固定练习权限（只读）'),
                    child: Text(
                      song == null
                          ? '保存后按曲目标识和配置文件计算'
                          : '解锁等级 ${song.requiredLevel} · 和弦阶段 ${song.requiredChordStage} · ${song.accessTier == 'FREE' ? '免费' : '会员'}',
                    ),
                  ),
                ),
                _dialogSelect(
                  '版权状态',
                  copyright,
                  const [
                    'PUBLIC_DOMAIN',
                    'SELF_OWNED',
                    'LICENSED',
                    'PENDING',
                    'RESTRICTED',
                  ],
                  (value) => setState(() => copyright = value),
                  width: 190,
                ),
                _dialogField(copyrightSource, '版权来源', width: 290),
                _dialogField(sortOrder, '排序', width: 120),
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
              if (title.text.trim().isEmpty) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('请填写曲目标题')));
                return;
              }
              Navigator.of(context).pop(
                SolfeggioAdminSong(
                  id: song?.id,
                  songKey: songKey.text.trim(),
                  title: title.text.trim(),
                  composer: composer.text.trim(),
                  difficulty: difficulty,
                  level: level,
                  requiredLevel: song?.requiredLevel ?? 0,
                  requiredChordStage: song?.requiredChordStage ?? 0,
                  accessTier: song?.accessTier ?? 'MEMBER',
                  coverUrl: cover.text.trim(),
                  copyrightStatus: copyright,
                  copyrightSource: copyrightSource.text.trim(),
                  onlineStatus: song?.onlineStatus ?? 'DRAFT',
                  sortOrder: int.tryParse(sortOrder.text.trim()) ?? 0,
                  updatedAt: song?.updatedAt,
                ),
              );
            },
            child: const Text('保存'),
          ),
        ],
      ),
    ),
  ).whenComplete(() {
    title.dispose();
    composer.dispose();
    songKey.dispose();
    cover.dispose();
    copyrightSource.dispose();
    sortOrder.dispose();
  });
}

Widget _dialogField(
  TextEditingController controller,
  String label, {
  double width = 180,
}) {
  return SizedBox(
    width: width,
    child: TextField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
    ),
  );
}

Widget _dialogSelect<T>(
  String label,
  T value,
  List<T> values,
  ValueChanged<T> onChanged, {
  double width = 120,
}) {
  return SizedBox(
    width: width,
    child: DropdownButtonFormField<T>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final item in values)
          DropdownMenuItem(value: item, child: Text('$item')),
      ],
      onChanged: (item) {
        if (item != null) onChanged(item);
      },
    ),
  );
}

String _difficulty(String value) => switch (value.toUpperCase()) {
  'EASY' => '简单',
  'MEDIUM' => '中等',
  'HARD' => '困难',
  _ => value,
};

String _online(String value) => switch (value.toUpperCase()) {
  'PUBLISHED' => '已发布',
  'DRAFT' => '草稿',
  'OFFLINE' => '已下架',
  _ => value,
};

String _copyright(String value) => switch (value.toUpperCase()) {
  'PUBLIC_DOMAIN' => '公有领域',
  'SELF_OWNED' => '自有版权',
  'LICENSED' => '已授权',
  'PENDING' => '待确认',
  'RESTRICTED' => '受限',
  _ => value,
};

String _short(String? value) {
  if (value == null || value.isEmpty) return '-';
  return value.replaceFirst('T', ' ').split('.').first;
}
