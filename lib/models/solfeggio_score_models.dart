import 'dart:convert';

/// 管理端结构化谱面文档。
///
/// 已知字段使用 App 当前规范；未知顶层字段会在结构化编辑和 JSON
/// 往返中原样保留。
class SolfeggioScoreDocument {
  SolfeggioScoreDocument({
    required this.schemaVersion,
    required this.title,
    required this.keySignature,
    required this.bpm,
    required this.timeSignature,
    required this.measureBeats,
    required this.phoneMelody,
    required this.grandStaff,
    required this.segments,
    required this.unknownTopLevel,
  });

  String schemaVersion;
  String title;
  String keySignature;
  int bpm;
  ScoreTimeSignature timeSignature;
  Map<int, double> measureBeats;
  List<ScoreNote> phoneMelody;
  List<ScoreNoteGroup> grandStaff;
  List<Object?> segments;
  Map<String, dynamic> unknownTopLevel;

  factory SolfeggioScoreDocument.empty({String title = ''}) {
    return SolfeggioScoreDocument(
      schemaVersion: '1.0',
      title: title,
      keySignature: 'C',
      bpm: 100,
      timeSignature: const ScoreTimeSignature(4, 4),
      measureBeats: <int, double>{1: 4},
      phoneMelody: <ScoreNote>[],
      grandStaff: <ScoreNoteGroup>[],
      segments: <Object?>[],
      unknownTopLevel: <String, dynamic>{},
    );
  }

  factory SolfeggioScoreDocument.fromJson(Map<String, dynamic> json) {
    const known = <String>{
      'schemaVersion',
      'title',
      'keySignature',
      'bpm',
      'timeSignature',
      'measureBeats',
      'phoneMelody',
      'grandStaff',
      'segments',
    };
    final signature = _map(json['timeSignature']);
    final beats = <int, double>{};
    _map(json['measureBeats']).forEach((key, value) {
      final measure = int.tryParse(key);
      final count = _double(value);
      if (measure != null && measure > 0 && count != null && count > 0) {
        beats[measure] = count;
      }
    });
    final phone = _parsePhoneMelody(json['phoneMelody']);
    final groups = _parseGrandStaff(
      json['grandStaff'],
      beatsPerMeasure:
          (signature['numerator'] as num?)?.toInt().clamp(1, 12).toInt() ?? 4,
    );
    for (final note in phone) {
      beats.putIfAbsent(note.measure, () => 4);
    }
    for (final group in groups) {
      beats.putIfAbsent(group.measure, () => 4);
    }
    final unknown = <String, dynamic>{};
    for (final entry in json.entries) {
      if (!known.contains(entry.key)) {
        unknown[entry.key] = _clone(entry.value);
      }
    }
    return SolfeggioScoreDocument(
      schemaVersion: '${json['schemaVersion'] ?? '1.0'}',
      title: '${json['title'] ?? ''}',
      keySignature: '${json['keySignature'] ?? 'C'}',
      bpm: (json['bpm'] as num?)?.toInt() ?? 100,
      timeSignature: ScoreTimeSignature(
        (signature['numerator'] as num?)?.toInt() ?? 4,
        (signature['denominator'] as num?)?.toInt() ?? 4,
      ),
      measureBeats: beats.isEmpty ? <int, double>{1: 4} : beats,
      phoneMelody: phone,
      grandStaff: groups,
      segments: _list(json['segments']).map(_clone).toList(),
      unknownTopLevel: unknown,
    );
  }

  Map<String, dynamic> toJson() {
    final result = <String, dynamic>{
      ...unknownTopLevel.map((key, value) => MapEntry(key, _clone(value))),
      'schemaVersion': schemaVersion,
      'title': title,
      'keySignature': keySignature,
      'bpm': bpm,
      'timeSignature': timeSignature.toJson(),
      'measureBeats': {
        for (final entry in measureBeats.entries) '${entry.key}': entry.value,
      },
      'phoneMelody': phoneMelody.map((item) => item.toJson()).toList(),
      'grandStaff': grandStaff.map((item) => item.toJson()).toList(),
      'segments': segments.map(_clone).toList(),
    };
    return result;
  }

  String prettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  SolfeggioScoreDocument copy() => SolfeggioScoreDocument.fromJson(toJson());

  List<int> get measures {
    final values = <int>{...measureBeats.keys};
    values.addAll(phoneMelody.map((item) => item.measure));
    values.addAll(grandStaff.map((item) => item.measure));
    final result = values.where((item) => item > 0).toList()..sort();
    return result.isEmpty ? <int>[1] : result;
  }
}

class ScoreTimeSignature {
  const ScoreTimeSignature(this.numerator, this.denominator);

  final int numerator;
  final int denominator;

  Map<String, dynamic> toJson() => {
    'numerator': numerator,
    'denominator': denominator,
  };
}

class ScoreNote {
  ScoreNote({
    required this.id,
    required this.label,
    required this.midi,
    required this.measure,
    required this.beat,
    required this.duration,
    required this.hand,
    Map<String, dynamic>? unknown,
  }) : unknown = unknown ?? <String, dynamic>{};

  String id;
  String label;
  int midi;
  int measure;
  double beat;
  double duration;
  String hand;
  Map<String, dynamic> unknown;

  factory ScoreNote.fromJson(Map<String, dynamic> json) {
    const known = <String>{
      'id',
      'label',
      'midi',
      'measure',
      'beat',
      'duration',
      'hand',
    };
    return ScoreNote(
      id: '${json['id'] ?? ''}',
      label: '${json['label'] ?? 'C4'}',
      midi: (json['midi'] as num?)?.toInt() ?? 60,
      measure: (json['measure'] as num?)?.toInt() ?? 1,
      beat: (json['beat'] as num?)?.toDouble() ?? 0,
      duration: (json['duration'] as num?)?.toDouble() ?? 1,
      hand: '${json['hand'] ?? 'right'}',
      unknown: {
        for (final entry in json.entries)
          if (!known.contains(entry.key)) entry.key: _clone(entry.value),
      },
    );
  }

  Map<String, dynamic> toJson() => {
    ...unknown,
    'id': id,
    'label': label,
    'midi': midi,
    'measure': measure,
    'beat': beat,
    'duration': duration,
    'hand': hand,
  };
}

class ScoreNoteGroup {
  ScoreNoteGroup({
    required this.id,
    required this.measure,
    required this.beat,
    required this.notes,
    Map<String, dynamic>? unknown,
  }) : unknown = unknown ?? <String, dynamic>{};

  String id;
  int measure;
  double beat;
  List<ScoreNote> notes;
  Map<String, dynamic> unknown;

  factory ScoreNoteGroup.fromJson(Map<String, dynamic> json) {
    const known = <String>{'id', 'measure', 'beat', 'notes'};
    final measure = (json['measure'] as num?)?.toInt() ?? 1;
    final beat = (json['beat'] as num?)?.toDouble() ?? 0;
    return ScoreNoteGroup(
      id: '${json['id'] ?? ''}',
      measure: measure,
      beat: beat,
      notes: _list(json['notes'])
          .whereType<Map>()
          .map(
            (item) => ScoreNote.fromJson({
              ...Map<String, dynamic>.from(item),
              'measure': item['measure'] ?? measure,
              'beat': item['beat'] ?? beat,
            }),
          )
          .toList(),
      unknown: {
        for (final entry in json.entries)
          if (!known.contains(entry.key)) entry.key: _clone(entry.value),
      },
    );
  }

  Map<String, dynamic> toJson() => {
    ...unknown,
    'id': id,
    'measure': measure,
    'beat': beat,
    'notes': notes.map((item) => item.toJson()).toList(),
  };
}

Map<String, dynamic> _map(Object? value) {
  return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
}

List<dynamic> _list(Object? value) => value is List ? value : <dynamic>[];

double? _double(Object? value) {
  if (value is num) return value.toDouble();
  if (value == null) return null;
  return double.tryParse('$value');
}

List<ScoreNote> _parsePhoneMelody(Object? value) {
  final result = <ScoreNote>[];
  final items = _list(value);
  for (var itemIndex = 0; itemIndex < items.length; itemIndex++) {
    final item = items[itemIndex];
    if (item is! Map) continue;
    final map = Map<String, dynamic>.from(item);
    final legacyNotes = map['notes'];
    if (legacyNotes is List &&
        legacyNotes.every((note) => note is num || note is String)) {
      final measure = (map['bar'] as num?)?.toInt() ?? itemIndex + 1;
      for (var noteIndex = 0; noteIndex < legacyNotes.length; noteIndex++) {
        final midi = legacyNotes[noteIndex] is num
            ? (legacyNotes[noteIndex] as num).toInt()
            : int.tryParse('${legacyNotes[noteIndex]}') ?? 60;
        result.add(
          ScoreNote(
            id: 'phone_${measure}_$noteIndex',
            label: _midiLabel(midi),
            midi: midi,
            measure: measure,
            beat: noteIndex.toDouble(),
            duration: 1,
            hand: 'right',
          ),
        );
      }
      continue;
    }
    result.add(ScoreNote.fromJson(map));
  }
  return result;
}

List<ScoreNoteGroup> _parseGrandStaff(
  Object? value, {
  required int beatsPerMeasure,
}) {
  if (value is List) {
    return value
        .whereType<Map>()
        .map((item) => ScoreNoteGroup.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }
  if (value is! Map) return <ScoreNoteGroup>[];
  final legacy = Map<String, dynamic>.from(value);
  final right = _list(legacy['rightHand']);
  final left = _list(legacy['leftHand']);
  final count = right.length > left.length ? right.length : left.length;
  final result = <ScoreNoteGroup>[];
  for (var index = 0; index < count; index++) {
    final measure = index ~/ beatsPerMeasure + 1;
    final beat = (index % beatsPerMeasure).toDouble();
    final notes = <ScoreNote>[];
    void addHand(List<dynamic> source, String hand) {
      if (index >= source.length) return;
      final chord = _list(source[index]);
      for (var noteIndex = 0; noteIndex < chord.length; noteIndex++) {
        final midi = chord[noteIndex] is num
            ? (chord[noteIndex] as num).toInt()
            : int.tryParse('${chord[noteIndex]}') ?? 60;
        notes.add(
          ScoreNote(
            id: '${hand}_${measure}_${index}_$noteIndex',
            label: _midiLabel(midi),
            midi: midi,
            measure: measure,
            beat: beat,
            duration: 1,
            hand: hand,
          ),
        );
      }
    }

    addHand(right, 'right');
    addHand(left, 'left');
    if (notes.isNotEmpty) {
      result.add(
        ScoreNoteGroup(
          id: 'group_${measure}_$index',
          measure: measure,
          beat: beat,
          notes: notes,
        ),
      );
    }
  }
  return result;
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
  final normalized = midi.clamp(0, 127);
  return '${names[normalized % 12]}${(normalized ~/ 12) - 1}';
}

Object? _clone(Object? value) {
  if (value == null || value is num || value is bool || value is String) {
    return value;
  }
  return jsonDecode(jsonEncode(value));
}
