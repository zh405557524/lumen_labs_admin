import 'package:flutter/material.dart';
import 'package:simple_sheet_music/simple_sheet_music.dart' as ssm;

import '../../../core/admin_ui.dart';
import '../../../models/solfeggio_score_models.dart';

class SolfeggioScorePreview extends StatelessWidget {
  const SolfeggioScorePreview({
    super.key,
    required this.document,
    required this.selectedMeasure,
    required this.zoom,
    this.selectedMidi,
    this.onMidiSelected,
  });

  final SolfeggioScoreDocument document;
  final int selectedMeasure;
  final double zoom;
  final int? selectedMidi;
  final ValueChanged<int>? onMidiSelected;

  @override
  Widget build(BuildContext context) {
    final measures = _measures(document, selectedMeasure);
    final width = (720.0 * zoom).clamp(560.0, 1500.0);
    final activeMidi = <int>{
      ...document.phoneMelody
          .where((note) => note.measure == selectedMeasure)
          .map((note) => note.midi),
      ...document.grandStaff
          .where((group) => group.measure == selectedMeasure)
          .expand((group) => group.notes)
          .map((note) => note.midi),
    };
    if (selectedMidi != null) activeMidi.add(selectedMidi!);
    return Column(
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: lineColor),
            borderRadius: BorderRadius.circular(9),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(14),
            child: ssm.SimpleGrandStaff(
              measures: measures,
              width: width,
              height: 250 * zoom.clamp(0.8, 1.35),
              timeSignature: ssm.TimeSignature(
                document.timeSignature.numerator.clamp(1, 12),
                document.timeSignature.denominator.clamp(1, 16),
              ),
              currentMeasureProgress: _progress(document, selectedMeasure),
              lineColor: const Color(0xFF687694),
              activeColor: primaryBlue,
              semanticLabel: '谱面预览，当前第 $selectedMeasure 小节',
            ),
          ),
        ),
        const SizedBox(height: 10),
        _PianoKeyboard(activeMidi: activeMidi, onSelected: onMidiSelected),
      ],
    );
  }
}

List<ssm.GrandStaffMeasure> _measures(
  SolfeggioScoreDocument document,
  int selectedMeasure,
) {
  final numbers = document.measures;
  return [
    for (final number in numbers)
      ssm.GrandStaffMeasure(
        number: number,
        beatCount:
            document.measureBeats[number] ??
            document.timeSignature.numerator.toDouble(),
        trebleEvents: _events(document, number, 'right', selectedMeasure),
        bassEvents: _events(document, number, 'left', selectedMeasure),
      ),
  ];
}

List<ssm.GrandStaffEvent> _events(
  SolfeggioScoreDocument document,
  int measure,
  String hand,
  int selectedMeasure,
) {
  final result = <ssm.GrandStaffEvent>[];
  final groups = document.grandStaff.where((item) => item.measure == measure);
  for (final group in groups) {
    final notes = group.notes.where((note) => note.hand == hand).toList();
    if (notes.isEmpty) continue;
    result.add(
      ssm.GrandStaffEvent(
        beat: group.beat,
        notes: notes
            .map(
              (note) => ssm.Note(
                _pitch(note),
                noteDuration: _duration(note.duration),
                accidental: _accidental(note.label),
                margin: EdgeInsets.zero,
                color: measure == selectedMeasure ? primaryBlue : inkColor,
              ),
            )
            .toList(),
      ),
    );
  }
  if (document.grandStaff.isEmpty && hand == 'right') {
    final byBeat = <double, List<ScoreNote>>{};
    for (final note in document.phoneMelody.where(
      (item) => item.measure == measure,
    )) {
      byBeat.putIfAbsent(note.beat, () => <ScoreNote>[]).add(note);
    }
    for (final entry in byBeat.entries) {
      result.add(
        ssm.GrandStaffEvent(
          beat: entry.key,
          notes: entry.value
              .map(
                (note) => ssm.Note(
                  _pitch(note),
                  noteDuration: _duration(note.duration),
                  accidental: _accidental(note.label),
                  margin: EdgeInsets.zero,
                  color: measure == selectedMeasure ? primaryBlue : inkColor,
                ),
              )
              .toList(),
        ),
      );
    }
  }
  result.sort((left, right) => left.beat.compareTo(right.beat));
  return result;
}

ssm.Pitch _pitch(ScoreNote note) {
  final normalized = note.label
      .trim()
      .toLowerCase()
      .replaceAll('#', '')
      .replaceAll('b', '');
  return ssm.Pitch.values.firstWhere(
    (value) => value.name == normalized,
    orElse: () {
      const naturalNames = <String>['c', 'd', 'e', 'f', 'g', 'a', 'b'];
      const semitones = <int>[0, 2, 4, 5, 7, 9, 11];
      final octave = (note.midi ~/ 12) - 1;
      final semitone = note.midi % 12;
      var best = 0;
      for (var index = 1; index < semitones.length; index++) {
        if ((semitones[index] - semitone).abs() <
            (semitones[best] - semitone).abs()) {
          best = index;
        }
      }
      final name = '${naturalNames[best]}$octave';
      return ssm.Pitch.values.firstWhere(
        (value) => value.name == name,
        orElse: () => ssm.Pitch.c4,
      );
    },
  );
}

ssm.Accidental? _accidental(String label) {
  if (label.contains('#')) return ssm.Accidental.sharp;
  if (label.contains('b')) return ssm.Accidental.flat;
  return null;
}

ssm.NoteDuration _duration(double duration) {
  if (duration >= 4) return ssm.NoteDuration.whole;
  if (duration >= 2) return ssm.NoteDuration.half;
  if (duration >= 1) return ssm.NoteDuration.quarter;
  if (duration >= 0.5) return ssm.NoteDuration.eighth;
  return ssm.NoteDuration.sixteenth;
}

double _progress(SolfeggioScoreDocument document, int selectedMeasure) {
  final index = document.measures.indexOf(selectedMeasure);
  if (index < 0) return 0;
  return index.toDouble();
}

class _PianoKeyboard extends StatelessWidget {
  const _PianoKeyboard({required this.activeMidi, this.onSelected});

  final Set<int> activeMidi;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    const whiteSemitones = <int>[0, 2, 4, 5, 7, 9, 11];
    final white = <int>[
      for (var midi = 48; midi <= 83; midi++)
        if (whiteSemitones.contains(midi % 12)) midi,
    ];
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: lineColor),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final midi in white)
            Expanded(
              child: InkWell(
                onTap: onSelected == null ? null : () => onSelected!(midi),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  decoration: BoxDecoration(
                    color: activeMidi.contains(midi) ? softBlue : Colors.white,
                    border: const Border(right: BorderSide(color: lineColor)),
                  ),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        _midiLabel(midi),
                        style: TextStyle(
                          color: activeMidi.contains(midi)
                              ? primaryBlue
                              : mutedText,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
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
