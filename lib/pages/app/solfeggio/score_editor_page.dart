import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/admin_models.dart';
import '../../../models/solfeggio_score_models.dart';
import 'score_preview.dart';

class SolfeggioScoreEditorPage extends StatefulWidget {
  const SolfeggioScoreEditorPage({
    super.key,
    required this.repository,
    required this.song,
    required this.arrangement,
    required this.onClose,
    required this.onSaved,
  });

  final AdminRepository repository;
  final SolfeggioAdminSong song;
  final SolfeggioAdminArrangement arrangement;
  final VoidCallback onClose;
  final ValueChanged<SolfeggioAdminArrangement> onSaved;

  @override
  State<SolfeggioScoreEditorPage> createState() =>
      _SolfeggioScoreEditorPageState();
}

class _SolfeggioScoreEditorPageState extends State<SolfeggioScoreEditorPage> {
  late SolfeggioAdminArrangement working;
  late SolfeggioScoreDocument document;
  late final TextEditingController titleController;
  late final TextEditingController keyController;
  late final TextEditingController jsonController;
  late String baseline;
  int selectedMeasure = 1;
  bool jsonMode = false;
  bool previewOnly = false;
  bool saving = false;
  double zoom = 1;
  String? jsonError;
  String? operationError;
  SolfeggioPublishCheck? validation;
  ScoreNote? selectedNote;

  @override
  void initState() {
    super.initState();
    working = widget.arrangement;
    document = working.sheetJson.isEmpty
        ? SolfeggioScoreDocument.empty(title: working.title)
        : SolfeggioScoreDocument.fromJson(working.sheetJson);
    if (!working.sheetJson.containsKey('title')) {
      document.title = working.title;
    }
    if (!working.sheetJson.containsKey('keySignature')) {
      document.keySignature = working.keySignature.isEmpty
          ? 'C'
          : working.keySignature;
    }
    if (!working.sheetJson.containsKey('bpm')) {
      document.bpm = working.bpm;
    }
    if (!working.sheetJson.containsKey('timeSignature')) {
      final parts = working.timeSignature.split('/');
      final numerator = parts.isEmpty ? null : int.tryParse(parts.first);
      final denominator = parts.length < 2 ? null : int.tryParse(parts[1]);
      document.timeSignature = ScoreTimeSignature(
        numerator ?? 4,
        denominator ?? 4,
      );
    }
    if (document.measureBeats.isEmpty) document.measureBeats[1] = 4;
    selectedMeasure = document.measures.first;
    titleController = TextEditingController(
      text: working.title.isEmpty ? widget.song.title : working.title,
    );
    keyController = TextEditingController(text: working.arrangementKey);
    jsonController = TextEditingController(text: document.prettyJson());
    baseline = _signature();
  }

  @override
  void dispose() {
    titleController.dispose();
    keyController.dispose();
    jsonController.dispose();
    super.dispose();
  }

  bool get dirty => _signature() != baseline;

  String _signature() => jsonEncode({
    'title': titleController.text,
    'key': keyController.text,
    'phone': working.phoneModeAvailable,
    'piano': working.pianoModeAvailable,
    'score': document.toJson(),
  });

  void _changed(VoidCallback mutation) {
    setState(() {
      mutation();
      validation = null;
      operationError = null;
      jsonController.text = document.prettyJson();
    });
  }

  SolfeggioAdminArrangement _payload() {
    document.title = titleController.text.trim();
    return working.copyWith(
      arrangementKey: keyController.text.trim(),
      title: titleController.text.trim(),
      keySignature: document.keySignature,
      timeSignature:
          '${document.timeSignature.numerator}/${document.timeSignature.denominator}',
      bpm: document.bpm,
      sheetJson: document.toJson(),
    );
  }

  Future<SolfeggioAdminArrangement?> _save({bool announce = true}) async {
    if (saving) return null;
    setState(() {
      saving = true;
      operationError = null;
    });
    try {
      final saved = await widget.repository.saveSolfeggioArrangement(
        _payload(),
      );
      if (!mounted) return null;
      setState(() {
        working = saved;
        document = SolfeggioScoreDocument.fromJson(saved.sheetJson);
        jsonController.text = document.prettyJson();
        baseline = _signature();
      });
      widget.onSaved(saved);
      if (announce) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('草稿已保存')));
      }
      return saved;
    } catch (value) {
      if (mounted) setState(() => operationError = readableError(value));
      return null;
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<SolfeggioPublishCheck?> _validate() async {
    if (saving) return null;
    setState(() {
      saving = true;
      operationError = null;
    });
    try {
      final result = await widget.repository.api.validateSolfeggioArrangement(
        _payload(),
      );
      if (!mounted) return null;
      setState(() => validation = result);
      return result;
    } catch (value) {
      if (mounted) setState(() => operationError = readableError(value));
      return null;
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _publish() async {
    final check = await _validate();
    if (check == null || !check.valid || !mounted) return;
    var saved = working;
    if (dirty || saved.id == null) {
      final result = await _save(announce: false);
      if (result == null) return;
      saved = result;
    }
    setState(() => saving = true);
    try {
      final published = await widget.repository.publishSolfeggioArrangement(
        saved,
        published: true,
      );
      if (!mounted) return;
      setState(() {
        working = published;
        baseline = _signature();
      });
      widget.onSaved(published);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('谱面已发布')));
    } catch (value) {
      if (mounted) setState(() => operationError = readableError(value));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _requestClose() async {
    if (!dirty) {
      widget.onClose();
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('离开谱面编辑？'),
        content: const Text('当前修改尚未保存，离开后将丢失。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('继续编辑'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('放弃修改'),
          ),
        ],
      ),
    );
    if (leave == true) widget.onClose();
  }

  void _applyJson() {
    try {
      final decoded = jsonDecode(jsonController.text);
      if (decoded is! Map) throw const FormatException('JSON 根节点必须是对象');
      final parsed = SolfeggioScoreDocument.fromJson(
        Map<String, dynamic>.from(decoded),
      );
      setState(() {
        document = parsed;
        selectedMeasure = document.measures.first;
        jsonError = null;
        validation = null;
      });
    } catch (value) {
      setState(() => jsonError = value.toString());
    }
  }

  void _addMeasure() {
    _changed(() {
      final next = document.measures.last + 1;
      document.measureBeats[next] = document.timeSignature.numerator.toDouble();
      selectedMeasure = next;
    });
  }

  void _deleteMeasure(int measure) {
    if (document.measures.length <= 1) return;
    _changed(() {
      document.measureBeats.remove(measure);
      document.phoneMelody.removeWhere((note) => note.measure == measure);
      document.grandStaff.removeWhere((group) => group.measure == measure);
      for (final note in document.phoneMelody) {
        if (note.measure > measure) note.measure -= 1;
      }
      for (final group in document.grandStaff) {
        if (group.measure > measure) {
          group.measure -= 1;
          for (final note in group.notes) {
            note.measure = group.measure;
          }
        }
      }
      final shifted = <int, double>{};
      for (final entry in document.measureBeats.entries) {
        shifted[entry.key > measure ? entry.key - 1 : entry.key] = entry.value;
      }
      document.measureBeats = shifted;
      selectedMeasure = document.measures.first;
      selectedNote = null;
    });
  }

  void _moveMeasure(int measure, int delta) {
    final target = measure + delta;
    if (!document.measures.contains(target)) return;
    _changed(() {
      for (final note in document.phoneMelody) {
        if (note.measure == measure) {
          note.measure = target;
        } else if (note.measure == target) {
          note.measure = measure;
        }
      }
      for (final group in document.grandStaff) {
        if (group.measure == measure) {
          group.measure = target;
        } else if (group.measure == target) {
          group.measure = measure;
        }
        for (final note in group.notes) {
          note.measure = group.measure;
        }
      }
      final sourceBeats = document.measureBeats[measure];
      final targetBeats = document.measureBeats[target];
      if (sourceBeats != null) document.measureBeats[target] = sourceBeats;
      if (targetBeats != null) document.measureBeats[measure] = targetBeats;
      selectedMeasure = target;
    });
  }

  void _addPhoneNote() {
    _changed(() {
      final note = ScoreNote(
        id: 'phone_${DateTime.now().microsecondsSinceEpoch}',
        label: 'C4',
        midi: 60,
        measure: selectedMeasure,
        beat: 0,
        duration: 1,
        hand: 'right',
      );
      document.phoneMelody.add(note);
      selectedNote = note;
    });
  }

  void _addGroup() {
    _changed(() {
      final now = DateTime.now().microsecondsSinceEpoch;
      final note = ScoreNote(
        id: 'note_$now',
        label: 'C4',
        midi: 60,
        measure: selectedMeasure,
        beat: 0,
        duration: 1,
        hand: 'right',
      );
      document.grandStaff.add(
        ScoreNoteGroup(
          id: 'group_$now',
          measure: selectedMeasure,
          beat: 0,
          notes: [note],
        ),
      );
      selectedNote = note;
    });
  }

  void _selectMidi(int midi) {
    final note = selectedNote;
    if (note == null) return;
    _changed(() {
      note.midi = midi;
      note.label = _midiLabel(midi);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: Container(
        color: pageBackground,
        child: Column(
          children: [
            _toolbar(),
            if (operationError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                child: ErrorBanner(message: operationError!),
              ),
            Expanded(
              child: previewOnly
                  ? _previewPane(fullPage: true)
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 1050) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(flex: 6, child: _editorPane()),
                              const VerticalDivider(width: 1),
                              Expanded(flex: 5, child: _previewPane()),
                            ],
                          );
                        }
                        return _editorPane(includePreview: true);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toolbar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: lineColor)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: '返回曲库',
            onPressed: _requestClose,
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 6),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: softBlue,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.music_note, color: primaryBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleController.text.isEmpty
                      ? widget.song.title
                      : titleController.text,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '${widget.song.title} · ${working.arrangementKey.isEmpty ? '新谱面' : working.arrangementKey}${dirty ? ' · 未保存' : ''}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: mutedText, fontSize: 12),
                ),
              ],
            ),
          ),
          if (saving)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          OutlinedButton.icon(
            onPressed: saving ? null : () => _save(),
            icon: const Icon(Icons.save_outlined),
            label: const Text('保存草稿'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: saving ? null : _validate,
            icon: const Icon(Icons.verified_outlined),
            label: const Text('校验'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => setState(() => previewOnly = !previewOnly),
            icon: Icon(
              previewOnly ? Icons.edit_outlined : Icons.visibility_outlined,
            ),
            label: Text(previewOnly ? '编辑' : '预览'),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: saving ? null : _publish,
            icon: const Icon(Icons.send_outlined),
            label: const Text('发布'),
          ),
        ],
      ),
    );
  }

  Widget _editorPane({bool includePreview = false}) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _basicInfo(),
        const SizedBox(height: 14),
        _modeAvailability(),
        const SizedBox(height: 14),
        ShellCard(
          title: '乐谱内容（sheetJson）',
          trailing: SegmentedTabs(
            tabs: const ['结构化编辑', 'JSON 高级模式'],
            selected: jsonMode ? 1 : 0,
            onChanged: (value) => setState(() => jsonMode = value == 1),
          ),
          padding: const EdgeInsets.all(14),
          child: jsonMode ? _jsonEditor() : _structuredEditor(),
        ),
        if (includePreview) ...[
          const SizedBox(height: 14),
          _previewPane(embedded: true),
        ],
        if (validation != null) ...[
          const SizedBox(height: 14),
          _validationCard(validation!),
        ],
      ],
    );
  }

  Widget _basicInfo() {
    return ShellCard(
      title: '基本信息',
      padding: const EdgeInsets.all(14),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          SizedBox(
            width: 300,
            child: TextField(
              controller: titleController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: '谱面标题'),
            ),
          ),
          SizedBox(
            width: 260,
            child: TextField(
              controller: keyController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'arrangementKey'),
            ),
          ),
          _select(
            label: '调号',
            value: document.keySignature,
            values: const ['C', 'G', 'D', 'A', 'F', 'Bb', 'Eb'],
            onChanged: (value) => _changed(() => document.keySignature = value),
          ),
          _select<int>(
            label: '拍号',
            value: document.timeSignature.numerator,
            values: const [2, 3, 4, 6],
            itemLabel: (value) =>
                '$value/${document.timeSignature.denominator}',
            onChanged: (value) => _changed(() {
              document.timeSignature = ScoreTimeSignature(
                value,
                document.timeSignature.denominator,
              );
            }),
          ),
          SizedBox(
            width: 150,
            child: TextFormField(
              key: ValueKey('bpm-${document.bpm}'),
              initialValue: '${document.bpm}',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'BPM'),
              onChanged: (value) {
                final parsed = int.tryParse(value);
                if (parsed != null) _changed(() => document.bpm = parsed);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeAvailability() {
    return ShellCard(
      title: '可用端',
      padding: const EdgeInsets.all(10),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          SizedBox(
            width: 290,
            child: SwitchListTile(
              value: working.phoneModeAvailable,
              title: const Text('手机模式可用'),
              subtitle: const Text('展示单旋律练习'),
              onChanged: (value) => setState(
                () => working = working.copyWith(phoneModeAvailable: value),
              ),
            ),
          ),
          SizedBox(
            width: 290,
            child: SwitchListTile(
              value: working.pianoModeAvailable,
              title: const Text('钢琴模式可用'),
              subtitle: const Text('展示双谱表与 MIDI 交互'),
              onChanged: (value) => setState(
                () => working = working.copyWith(pianoModeAvailable: value),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _structuredEditor() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final measures = _measureList();
        final content = _measureContent();
        return constraints.maxWidth >= 620
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 220, child: measures),
                  const SizedBox(width: 12),
                  Expanded(child: content),
                ],
              )
            : Column(children: [measures, const SizedBox(height: 12), content]);
      },
    );
  }

  Widget _measureList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                '小节列表',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            TextButton.icon(
              onPressed: _addMeasure,
              icon: const Icon(Icons.add, size: 17),
              label: const Text('新增'),
            ),
          ],
        ),
        for (final measure in document.measures)
          Container(
            margin: const EdgeInsets.only(bottom: 7),
            decoration: BoxDecoration(
              color: measure == selectedMeasure ? softBlue : Colors.white,
              border: Border.all(
                color: measure == selectedMeasure ? primaryBlue : lineColor,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListTile(
              dense: true,
              selected: measure == selectedMeasure,
              title: Text(
                '第 $measure 小节',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${document.measureBeats[measure] ?? document.timeSignature.numerator} 拍 · '
                '${document.phoneMelody.where((note) => note.measure == measure).length + document.grandStaff.where((group) => group.measure == measure).length} 组',
              ),
              onTap: () => setState(() {
                selectedMeasure = measure;
                selectedNote = null;
              }),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'up') _moveMeasure(measure, -1);
                  if (value == 'down') _moveMeasure(measure, 1);
                  if (value == 'delete') _deleteMeasure(measure);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'up', child: Text('上移')),
                  PopupMenuItem(value: 'down', child: Text('下移')),
                  PopupMenuItem(value: 'delete', child: Text('删除小节')),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _measureContent() {
    final phone =
        document.phoneMelody
            .where((note) => note.measure == selectedMeasure)
            .toList()
          ..sort((left, right) => left.beat.compareTo(right.beat));
    final groups =
        document.grandStaff
            .where((group) => group.measure == selectedMeasure)
            .toList()
          ..sort((left, right) => left.beat.compareTo(right.beat));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '第 $selectedMeasure 小节',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            SizedBox(
              width: 110,
              child: TextFormField(
                key: ValueKey(
                  'beats-$selectedMeasure-${document.measureBeats[selectedMeasure]}',
                ),
                initialValue: '${document.measureBeats[selectedMeasure] ?? 4}',
                decoration: const InputDecoration(labelText: '小节拍数'),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final parsed = double.tryParse(value);
                  if (parsed != null && parsed > 0) {
                    _changed(
                      () => document.measureBeats[selectedMeasure] = parsed,
                    );
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _EditSection(
          title: '手机旋律',
          action: TextButton.icon(
            onPressed: _addPhoneNote,
            icon: const Icon(Icons.add, size: 17),
            label: const Text('新增音符'),
          ),
          child: phone.isEmpty
              ? const EmptyState(label: '当前小节暂无手机旋律')
              : Column(
                  children: [
                    for (final note in phone)
                      _noteRow(
                        note,
                        onDelete: () =>
                            _changed(() => document.phoneMelody.remove(note)),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        _EditSection(
          title: '钢琴大谱表音符组 / 和弦',
          action: TextButton.icon(
            onPressed: _addGroup,
            icon: const Icon(Icons.add, size: 17),
            label: const Text('新增音符组'),
          ),
          child: groups.isEmpty
              ? const EmptyState(label: '当前小节暂无大谱表音符组')
              : Column(
                  children: [for (final group in groups) _groupEditor(group)],
                ),
        ),
      ],
    );
  }

  Widget _groupEditor(ScoreNoteGroup group) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFC),
        border: Border.all(color: lineColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  group.id,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              SizedBox(
                width: 92,
                child: TextFormField(
                  key: ValueKey('${group.id}-beat-${group.beat}'),
                  initialValue: '${group.beat}',
                  decoration: const InputDecoration(labelText: '拍位'),
                  onChanged: (value) {
                    final parsed = double.tryParse(value);
                    if (parsed != null) {
                      _changed(() {
                        group.beat = parsed;
                        for (final note in group.notes) {
                          note.beat = parsed;
                        }
                      });
                    }
                  },
                ),
              ),
              IconButton(
                tooltip: '新增和弦音',
                onPressed: () => _changed(() {
                  final note = ScoreNote(
                    id: 'note_${DateTime.now().microsecondsSinceEpoch}',
                    label: 'E4',
                    midi: 64,
                    measure: group.measure,
                    beat: group.beat,
                    duration: 1,
                    hand: 'right',
                  );
                  group.notes.add(note);
                  selectedNote = note;
                }),
                icon: const Icon(Icons.add_circle_outline),
              ),
              IconButton(
                tooltip: '删除音符组',
                onPressed: () =>
                    _changed(() => document.grandStaff.remove(group)),
                icon: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFFD92D20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final note in group.notes)
            _noteRow(
              note,
              onDelete: () => _changed(() => group.notes.remove(note)),
            ),
        ],
      ),
    );
  }

  Widget _noteRow(ScoreNote note, {required VoidCallback onDelete}) {
    final selected = identical(note, selectedNote);
    return InkWell(
      onTap: () => setState(() => selectedNote = note),
      child: Container(
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selected ? softBlue : Colors.white,
          border: Border.all(color: selected ? primaryBlue : lineColor),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 84,
              child: TextFormField(
                key: ValueKey('${note.id}-label-${note.label}'),
                initialValue: note.label,
                decoration: const InputDecoration(labelText: '音高'),
                onChanged: (value) => _changed(() => note.label = value.trim()),
              ),
            ),
            SizedBox(
              width: 78,
              child: TextFormField(
                key: ValueKey('${note.id}-midi-${note.midi}'),
                initialValue: '${note.midi}',
                decoration: const InputDecoration(labelText: 'MIDI'),
                onChanged: (value) {
                  final parsed = int.tryParse(value);
                  if (parsed != null) _changed(() => note.midi = parsed);
                },
              ),
            ),
            SizedBox(
              width: 74,
              child: TextFormField(
                key: ValueKey('${note.id}-beat-${note.beat}'),
                initialValue: '${note.beat}',
                decoration: const InputDecoration(labelText: '拍位'),
                onChanged: (value) {
                  final parsed = double.tryParse(value);
                  if (parsed != null) _changed(() => note.beat = parsed);
                },
              ),
            ),
            _select<double>(
              label: '时值',
              value: note.duration,
              values: const [0.25, 0.5, 1, 2, 4],
              itemLabel: (value) => '$value',
              width: 92,
              onChanged: (value) => _changed(() => note.duration = value),
            ),
            _select(
              label: '左右手',
              value: note.hand,
              values: const ['right', 'left'],
              itemLabel: (value) => value == 'right' ? '右手' : '左手',
              width: 100,
              onChanged: (value) => _changed(() => note.hand = value),
            ),
            IconButton(
              tooltip: '删除音符',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, color: Color(0xFFD92D20)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _jsonEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '编辑后需点击“应用 JSON”才会更新结构化内容；解析失败时原文保留。',
          style: TextStyle(color: mutedText),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: jsonController,
          minLines: 18,
          maxLines: 32,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          decoration: InputDecoration(
            errorText: jsonError,
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _applyJson,
            icon: const Icon(Icons.check),
            label: const Text('应用 JSON'),
          ),
        ),
      ],
    );
  }

  Widget _previewPane({bool fullPage = false, bool embedded = false}) {
    final child = ListView(
      padding: EdgeInsets.all(fullPage ? 26 : 16),
      children: [
        ShellCard(
          title: '乐谱预览',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: '缩小',
                onPressed: zoom <= 0.75
                    ? null
                    : () => setState(() => zoom -= 0.1),
                icon: const Icon(Icons.remove),
              ),
              Text('${(zoom * 100).round()}%'),
              IconButton(
                tooltip: '放大',
                onPressed: zoom >= 1.5
                    ? null
                    : () => setState(() => zoom += 0.1),
                icon: const Icon(Icons.add),
              ),
              IconButton(
                tooltip: '全屏预览',
                onPressed: _showFullPreview,
                icon: const Icon(Icons.fullscreen),
              ),
            ],
          ),
          padding: const EdgeInsets.all(12),
          child: SolfeggioScorePreview(
            document: document,
            selectedMeasure: selectedMeasure,
            zoom: zoom,
            selectedMidi: selectedNote?.midi,
            onMidiSelected: selectedNote == null ? null : _selectMidi,
          ),
        ),
        const SizedBox(height: 14),
        if (validation != null) _validationCard(validation!),
      ],
    );
    return embedded ? SizedBox(height: 620, child: child) : child;
  }

  Future<void> _showFullPreview() {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text(titleController.text),
            actions: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          body: Container(
            color: pageBackground,
            padding: const EdgeInsets.all(24),
            child: SolfeggioScorePreview(
              document: document,
              selectedMeasure: selectedMeasure,
              zoom: zoom,
              selectedMidi: selectedNote?.midi,
              onMidiSelected: selectedNote == null ? null : _selectMidi,
            ),
          ),
        ),
      ),
    );
  }

  Widget _validationCard(SolfeggioPublishCheck result) {
    return ShellCard(
      title: '发布检查 / 校验结果',
      trailing: StatusTag(
        result.valid ? '校验通过' : '${result.errors} 项错误',
        color: result.valid ? const Color(0xFF079455) : const Color(0xFFD92D20),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          for (final item in result.checks)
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
      ),
    );
  }

  Widget _select<T>({
    required String label,
    required T value,
    required List<T> values,
    required ValueChanged<T> onChanged,
    String Function(T)? itemLabel,
    double width = 140,
  }) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final item in values)
            DropdownMenuItem(
              value: item,
              child: Text(itemLabel?.call(item) ?? '$item'),
            ),
        ],
        onChanged: (item) {
          if (item != null) onChanged(item);
        },
      ),
    );
  }
}

class _EditSection extends StatelessWidget {
  const _EditSection({
    required this.title,
    required this.action,
    required this.child,
  });

  final String title;
  final Widget action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: lineColor),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              action,
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

String _midiLabel(int midi) {
  const names = <String>[
    'C',
    'C#',
    'D',
    'D#',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'A#',
    'B',
  ];
  return '${names[midi % 12]}${(midi ~/ 12) - 1}';
}
