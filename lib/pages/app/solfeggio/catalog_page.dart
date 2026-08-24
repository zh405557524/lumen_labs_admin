import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../core/formatters.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../page_helpers.dart';

class SolfeggioCatalogPage extends StatefulWidget {
  const SolfeggioCatalogPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<SolfeggioCatalogPage> createState() => _SolfeggioCatalogPageState();
}

class _SolfeggioCatalogPageState extends State<SolfeggioCatalogPage> {
  final keyword = TextEditingController();
  int tab = 0;
  bool loading = true;
  String? error;
  SolfeggioAdminSong? selectedSong;
  List<SolfeggioAdminSong> songs = [];
  List<SolfeggioAdminArrangement> arrangements = [];

  @override
  void initState() {
    super.initState();
    _loadSongs();
  }

  @override
  void dispose() {
    keyword.dispose();
    super.dispose();
  }

  Future<void> _loadSongs({bool force = true}) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      songs = await widget.repository.loadSolfeggioSongs(
        keyword: keyword.text.trim(),
        force: force,
      );
      if (selectedSong != null) {
        selectedSong = songs
            .where((item) => item.id == selectedSong!.id)
            .firstOrNull;
      }
      if (selectedSong == null && songs.isNotEmpty) {
        selectedSong = songs.first;
      }
      if (selectedSong != null) {
        arrangements = await widget.repository.loadSolfeggioArrangements(
          selectedSong!.id!,
          force: force,
        );
      }
    } catch (exception) {
      error = readableError(exception);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadArrangements(SolfeggioAdminSong song) async {
    setState(() {
      selectedSong = song;
      loading = true;
      error = null;
    });
    try {
      arrangements = await widget.repository.loadSolfeggioArrangements(
        song.id!,
        force: true,
      );
    } catch (exception) {
      error = readableError(exception);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        Row(
          children: [
            SegmentedTabs(
              tabs: const ['曲库', '谱面'],
              selected: tab,
              onChanged: (value) => setState(() => tab = value),
            ),
            const Spacer(),
            SecondaryActionButton(
              label: '初始化默认曲库',
              icon: Icons.library_add_check_outlined,
              onPressed: loading ? null : _seedDefaultCatalog,
            ),
          ],
        ),
        if (error != null) ErrorBanner(message: error!),
        if (tab == 0) _songsView() else _arrangementsView(),
      ],
    );
  }

  Widget _songsView() {
    return Column(
      children: [
        FilterCard(
          title: '曲库筛选',
          children: [
            FilterTextField(controller: keyword, hint: '标题 / 作曲者 / songKey'),
            PrimaryActionButton(
              label: loading ? '加载中' : '搜索',
              icon: Icons.search,
              onPressed: loading ? null : _loadSongs,
            ),
            SecondaryActionButton(
              label: '重置',
              icon: Icons.refresh,
              onPressed: loading
                  ? null
                  : () {
                      keyword.clear();
                      _loadSongs();
                    },
            ),
            PrimaryActionButton(
              label: '新增歌曲',
              icon: Icons.add,
              onPressed: loading ? null : () => _openSongDialog(),
            ),
          ],
        ),
        const SizedBox(height: 24),
        ShellCard(
          title: '钢琴视奏曲库',
          child: loading && songs.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : songs.isEmpty
              ? const EmptyState(label: '暂无曲库数据')
              : AdminDataTable(
                  columns: const [
                    'ID',
                    '标题',
                    '作曲者',
                    '难度',
                    '等级',
                    '版权',
                    '状态',
                    '排序',
                    '更新时间',
                    '操作',
                  ],
                  rows: [
                    for (final song in songs)
                      DataRow(
                        selected: selectedSong?.id == song.id,
                        cells: [
                          DataCell(Text('${song.id ?? '-'}')),
                          DataCell(
                            SizedBox(width: 180, child: Text(song.title)),
                          ),
                          DataCell(
                            Text(song.composer.isEmpty ? '-' : song.composer),
                          ),
                          tagCell(_difficultyLabel(song.difficulty)),
                          DataCell(
                            Text('${song.level} / 解锁 ${song.requiredLevel}'),
                          ),
                          tagCell(_copyrightLabel(song.copyrightStatus)),
                          tagCell(_statusLabel(song.onlineStatus)),
                          DataCell(Text('${song.sortOrder}')),
                          DataCell(Text(formatDate(song.updatedAt))),
                          actionCell([
                            textAction('谱面', () {
                              setState(() => tab = 1);
                              _loadArrangements(song);
                            }),
                            textAction('编辑', () => _openSongDialog(song: song)),
                            textAction(
                              song.published ? '下架' : '发布',
                              () => _toggleSongPublish(song),
                              danger: song.published,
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

  Widget _arrangementsView() {
    final song = selectedSong;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShellCard(
          title: '当前歌曲',
          trailing: PrimaryActionButton(
            label: '新增谱面',
            icon: Icons.add,
            onPressed: song == null || loading
                ? null
                : () => _openArrangementDialog(songId: song.id!),
          ),
          child: Wrap(
            spacing: 14,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 360,
                child: DropdownButtonFormField<int>(
                  initialValue: song?.id,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.music_note_outlined),
                    labelText: '选择歌曲',
                  ),
                  items: [
                    for (final item in songs)
                      DropdownMenuItem<int>(
                        value: item.id,
                        child: Text(
                          item.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    final next = songs
                        .where((item) => item.id == value)
                        .firstOrNull;
                    if (next != null) _loadArrangements(next);
                  },
                ),
              ),
              if (song != null) ...[
                StatusTag(_statusLabel(song.onlineStatus)),
                StatusTag(
                  _difficultyLabel(song.difficulty),
                  color: primaryBlue,
                ),
                Text(
                  'songKey: ${song.songKey.isEmpty ? '-' : song.songKey}',
                  style: const TextStyle(
                    color: mutedText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        ShellCard(
          title: '谱面列表',
          child: song == null
              ? const EmptyState(label: '请先选择歌曲')
              : loading && arrangements.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : arrangements.isEmpty
              ? const EmptyState(label: '暂无谱面')
              : AdminDataTable(
                  columns: const [
                    'ID',
                    '标题',
                    '模式',
                    '谱表',
                    '调号 / 拍号',
                    'BPM',
                    '可用端',
                    '状态',
                    '更新时间',
                    '操作',
                  ],
                  rows: [
                    for (final item in arrangements)
                      DataRow(
                        cells: [
                          DataCell(Text('${item.id ?? '-'}')),
                          DataCell(
                            SizedBox(
                              width: 180,
                              child: Text(
                                item.title.isEmpty
                                    ? item.arrangementKey
                                    : item.title,
                              ),
                            ),
                          ),
                          tagCell(_modeLabel(item.mode)),
                          DataCell(
                            Text(item.staffType.isEmpty ? '-' : item.staffType),
                          ),
                          DataCell(
                            Text(
                              '${item.keySignature.isEmpty ? '-' : item.keySignature} / ${item.timeSignature.isEmpty ? '-' : item.timeSignature}',
                            ),
                          ),
                          DataCell(Text('${item.bpm}')),
                          DataCell(Text(_availableModes(item))),
                          tagCell(_statusLabel(item.status)),
                          DataCell(Text(formatDate(item.updatedAt))),
                          actionCell([
                            textAction(
                              '编辑',
                              () => _openArrangementDialog(
                                songId: item.songId,
                                item: item,
                              ),
                            ),
                            textAction(
                              item.published ? '下架' : '发布',
                              () => _toggleArrangementPublish(item),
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

  Future<void> _openSongDialog({SolfeggioAdminSong? song}) async {
    final saved = await showDialog<SolfeggioAdminSong>(
      context: context,
      builder: (_) => _SongDialog(song: song),
    );
    if (saved == null) return;
    try {
      final result = await widget.repository.saveSolfeggioSong(saved);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('歌曲已保存：${result.title}')));
      }
      await _loadSongs(force: true);
    } catch (exception) {
      _showError(exception);
    }
  }

  Future<void> _openArrangementDialog({
    required int songId,
    SolfeggioAdminArrangement? item,
  }) async {
    final saved = await showDialog<SolfeggioAdminArrangement>(
      context: context,
      builder: (_) => _ArrangementDialog(songId: songId, item: item),
    );
    if (saved == null) return;
    try {
      final result = await widget.repository.saveSolfeggioArrangement(saved);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '谱面已保存：${result.title.isEmpty ? result.arrangementKey : result.title}',
            ),
          ),
        );
      }
      arrangements = await widget.repository.loadSolfeggioArrangements(
        songId,
        force: true,
      );
      if (mounted) setState(() {});
    } catch (exception) {
      _showError(exception);
    }
  }

  Future<void> _toggleSongPublish(SolfeggioAdminSong song) async {
    if (song.id == null) return;
    final publish = !song.published;
    final reason = await askReason(
      context,
      title: publish ? '发布歌曲' : '下架歌曲',
      message: publish
          ? '发布前请确认版权状态允许发布，且至少已有可发布谱面。\n歌曲：${song.title}'
          : '下架后 App 曲库不再展示该歌曲。\n歌曲：${song.title}',
      confirmLabel: publish ? '确认发布' : '确认下架',
      danger: !publish,
    );
    if (reason == null) return;
    try {
      await widget.repository.publishSolfeggioSong(song, published: publish);
      await _loadSongs(force: true);
    } catch (exception) {
      _showError(exception);
    }
  }

  Future<void> _toggleArrangementPublish(SolfeggioAdminArrangement item) async {
    if (item.id == null) return;
    final publish = !item.published;
    final reason = await askReason(
      context,
      title: publish ? '发布谱面' : '下架谱面',
      message: publish
          ? '发布前请确认 sheetJson 不为空，且至少启用一种练习模式。\n谱面：${item.title.isEmpty ? item.arrangementKey : item.title}'
          : '下架后 App 不能继续选择该谱面练习。',
      confirmLabel: publish ? '确认发布' : '确认下架',
      danger: !publish,
    );
    if (reason == null) return;
    try {
      await widget.repository.publishSolfeggioArrangement(
        item,
        published: publish,
      );
      arrangements = await widget.repository.loadSolfeggioArrangements(
        item.songId,
        force: true,
      );
      if (mounted) setState(() {});
    } catch (exception) {
      _showError(exception);
    }
  }

  Future<void> _seedDefaultCatalog() async {
    final reason = await askReason(
      context,
      title: '初始化默认曲库',
      message: '将调用后端默认曲库初始化接口。已有曲库通常不会重复写入，但请确认当前环境正确。',
      confirmLabel: '确认初始化',
    );
    if (reason == null) return;
    try {
      final result = await widget.repository.seedSolfeggioDefaultCatalog();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('默认曲库已初始化：${result['seededSongs'] ?? 0} 首')),
        );
      }
      await _loadSongs(force: true);
    } catch (exception) {
      _showError(exception);
    }
  }

  void _showError(Object exception) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(readableError(exception))));
  }
}

class _SongDialog extends StatefulWidget {
  const _SongDialog({this.song});

  final SolfeggioAdminSong? song;

  @override
  State<_SongDialog> createState() => _SongDialogState();
}

class _SongDialogState extends State<_SongDialog> {
  late final TextEditingController songKey;
  late final TextEditingController title;
  late final TextEditingController composer;
  late final TextEditingController level;
  late final TextEditingController requiredLevel;
  late final TextEditingController coverUrl;
  late final TextEditingController copyrightSource;
  late final TextEditingController sortOrder;
  String difficulty = 'EASY';
  String copyrightStatus = 'PUBLIC_DOMAIN';

  @override
  void initState() {
    super.initState();
    final song = widget.song;
    songKey = TextEditingController(text: song?.songKey ?? '');
    title = TextEditingController(text: song?.title ?? '');
    composer = TextEditingController(text: song?.composer ?? '');
    level = TextEditingController(text: '${song?.level ?? 1}');
    requiredLevel = TextEditingController(text: '${song?.requiredLevel ?? 0}');
    coverUrl = TextEditingController(text: song?.coverUrl ?? '');
    copyrightSource = TextEditingController(text: song?.copyrightSource ?? '');
    sortOrder = TextEditingController(text: '${song?.sortOrder ?? 0}');
    difficulty = song?.difficulty ?? 'EASY';
    copyrightStatus = song?.copyrightStatus ?? 'PUBLIC_DOMAIN';
  }

  @override
  void dispose() {
    songKey.dispose();
    title.dispose();
    composer.dispose();
    level.dispose();
    requiredLevel.dispose();
    coverUrl.dispose();
    copyrightSource.dispose();
    sortOrder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.song == null ? '新增歌曲' : '编辑歌曲'),
      content: SizedBox(
        width: 760,
        child: SingleChildScrollView(
          child: Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              LabeledFilterTextField(controller: title, label: '标题'),
              LabeledFilterTextField(controller: composer, label: '作曲者'),
              LabeledFilterTextField(
                controller: songKey,
                label: 'songKey',
                helper: '为空时由后端生成',
              ),
              LabeledFilterSelect<String>(
                value: difficulty,
                label: '难度',
                items: enumItems(const {
                  'EASY': '简单',
                  'NORMAL': '普通',
                  'HARD': '困难',
                }),
                onChanged: (value) =>
                    setState(() => difficulty = value ?? 'EASY'),
              ),
              LabeledFilterTextField(
                controller: level,
                label: '等级',
                keyboardType: TextInputType.number,
              ),
              LabeledFilterTextField(
                controller: requiredLevel,
                label: '解锁等级',
                keyboardType: TextInputType.number,
              ),
              LabeledFilterSelect<String>(
                value: copyrightStatus,
                label: '版权状态',
                items: enumItems(const {
                  'PUBLIC_DOMAIN': '公版',
                  'SELF_OWNED': '自有',
                  'LICENSED': '授权',
                  'RESTRICTED': '受限',
                }),
                onChanged: (value) =>
                    setState(() => copyrightStatus = value ?? 'PUBLIC_DOMAIN'),
              ),
              LabeledFilterTextField(
                controller: copyrightSource,
                label: '版权来源',
              ),
              LabeledFilterTextField(
                controller: sortOrder,
                label: '排序',
                keyboardType: TextInputType.number,
              ),
              LabeledFilterTextField(
                controller: coverUrl,
                label: '封面 URL',
                width: 500,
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
        FilledButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }

  void _submit() {
    if (title.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请填写歌曲标题')));
      return;
    }
    Navigator.of(context).pop(
      SolfeggioAdminSong(
        id: widget.song?.id,
        songKey: songKey.text.trim(),
        title: title.text.trim(),
        composer: composer.text.trim(),
        difficulty: difficulty,
        level: int.tryParse(level.text.trim()) ?? 1,
        requiredLevel: int.tryParse(requiredLevel.text.trim()) ?? 0,
        coverUrl: coverUrl.text.trim(),
        copyrightStatus: copyrightStatus,
        copyrightSource: copyrightSource.text.trim(),
        onlineStatus: widget.song?.onlineStatus ?? 'DRAFT',
        sortOrder: int.tryParse(sortOrder.text.trim()) ?? 0,
        updatedAt: widget.song?.updatedAt,
      ),
    );
  }
}

class _ArrangementDialog extends StatefulWidget {
  const _ArrangementDialog({required this.songId, this.item});

  final int songId;
  final SolfeggioAdminArrangement? item;

  @override
  State<_ArrangementDialog> createState() => _ArrangementDialogState();
}

class _ArrangementDialogState extends State<_ArrangementDialog> {
  late final TextEditingController arrangementKey;
  late final TextEditingController title;
  late final TextEditingController staffType;
  late final TextEditingController keySignature;
  late final TextEditingController timeSignature;
  late final TextEditingController bpm;
  late final TextEditingController sheetJson;
  String mode = 'PHONE';
  bool phoneModeAvailable = true;
  bool pianoModeAvailable = false;
  String? jsonError;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    arrangementKey = TextEditingController(text: item?.arrangementKey ?? '');
    title = TextEditingController(text: item?.title ?? '');
    staffType = TextEditingController(text: item?.staffType ?? '');
    keySignature = TextEditingController(text: item?.keySignature ?? 'C');
    timeSignature = TextEditingController(text: item?.timeSignature ?? '4/4');
    bpm = TextEditingController(text: '${item?.bpm ?? 80}');
    sheetJson = TextEditingController(
      text: const JsonEncoder.withIndent(
        '  ',
      ).convert(item?.sheetJson ?? <String, dynamic>{}),
    );
    mode = item?.mode ?? 'PHONE';
    phoneModeAvailable = item?.phoneModeAvailable ?? true;
    pianoModeAvailable = item?.pianoModeAvailable ?? false;
  }

  @override
  void dispose() {
    arrangementKey.dispose();
    title.dispose();
    staffType.dispose();
    keySignature.dispose();
    timeSignature.dispose();
    bpm.dispose();
    sheetJson.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? '新增谱面' : '编辑谱面'),
      content: SizedBox(
        width: 860,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  LabeledFilterTextField(controller: title, label: '标题'),
                  LabeledFilterTextField(
                    controller: arrangementKey,
                    label: 'arrangementKey',
                    helper: '为空时由后端生成',
                  ),
                  LabeledFilterSelect<String>(
                    value: mode,
                    label: '模式',
                    items: enumItems(const {'PHONE': '手机模式', 'PIANO': '钢琴模式'}),
                    onChanged: (value) => setState(() {
                      mode = value ?? 'PHONE';
                      phoneModeAvailable =
                          mode == 'PHONE' || phoneModeAvailable;
                      pianoModeAvailable =
                          mode == 'PIANO' || pianoModeAvailable;
                    }),
                  ),
                  LabeledFilterTextField(
                    controller: staffType,
                    label: '谱表',
                    helper: 'TREBLE / GRAND',
                  ),
                  LabeledFilterTextField(controller: keySignature, label: '调号'),
                  LabeledFilterTextField(
                    controller: timeSignature,
                    label: '拍号',
                  ),
                  LabeledFilterTextField(
                    controller: bpm,
                    label: 'BPM',
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 18,
                children: [
                  FilterChip(
                    label: const Text('手机模式可用'),
                    selected: phoneModeAvailable,
                    onSelected: (value) =>
                        setState(() => phoneModeAvailable = value),
                  ),
                  FilterChip(
                    label: const Text('钢琴模式可用'),
                    selected: pianoModeAvailable,
                    onSelected: (value) =>
                        setState(() => pianoModeAvailable = value),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: sheetJson,
                minLines: 12,
                maxLines: 18,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'sheetJson',
                  helperText: '第一版使用 JSON 编辑，发布前后端会校验不能为空',
                  errorText: jsonError,
                  alignLabelWithHint: true,
                ),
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
        FilledButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }

  void _submit() {
    Map<String, dynamic> parsed;
    try {
      parsed = asMap(
        jsonDecode(sheetJson.text.trim().isEmpty ? '{}' : sheetJson.text),
      );
    } catch (_) {
      setState(() => jsonError = 'JSON 格式不正确');
      return;
    }
    if (!phoneModeAvailable && !pianoModeAvailable) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('至少启用一种练习模式')));
      return;
    }
    Navigator.of(context).pop(
      SolfeggioAdminArrangement(
        id: widget.item?.id,
        songId: widget.songId,
        arrangementKey: arrangementKey.text.trim(),
        title: title.text.trim(),
        mode: mode,
        staffType: staffType.text.trim(),
        keySignature: keySignature.text.trim(),
        timeSignature: timeSignature.text.trim(),
        bpm: int.tryParse(bpm.text.trim()) ?? 80,
        phoneModeAvailable: phoneModeAvailable,
        pianoModeAvailable: pianoModeAvailable,
        status: widget.item?.status ?? 'DRAFT',
        sheetJson: parsed,
        updatedAt: widget.item?.updatedAt,
      ),
    );
  }
}

String _difficultyLabel(String value) {
  return switch (value.toUpperCase()) {
    'EASY' => '简单',
    'NORMAL' => '普通',
    'HARD' => '困难',
    _ => value.isEmpty ? '-' : value,
  };
}

String _copyrightLabel(String value) {
  return switch (value.toUpperCase()) {
    'PUBLIC_DOMAIN' => '公版',
    'SELF_OWNED' => '自有',
    'LICENSED' => '授权',
    'RESTRICTED' => '受限',
    _ => value.isEmpty ? '-' : value,
  };
}

String _statusLabel(String value) {
  return switch (value.toUpperCase()) {
    'PUBLISHED' => '已发布',
    'DRAFT' => '草稿',
    'ARCHIVED' => '已归档',
    _ => value.isEmpty ? '-' : value,
  };
}

String _modeLabel(String value) {
  return switch (value.toUpperCase()) {
    'PHONE' => '手机',
    'PIANO' => '钢琴',
    _ => value.isEmpty ? '-' : value,
  };
}

String _availableModes(SolfeggioAdminArrangement item) {
  final modes = <String>[];
  if (item.phoneModeAvailable) modes.add('手机');
  if (item.pianoModeAvailable) modes.add('钢琴');
  return modes.isEmpty ? '-' : modes.join(' / ');
}
