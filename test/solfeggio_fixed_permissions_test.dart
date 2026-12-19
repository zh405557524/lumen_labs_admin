import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_labs_admin/models/admin_models.dart';

void main() {
  test(
    'fixed permissions are displayed but never submitted as content edits',
    () {
      final song = SolfeggioAdminSong.fromJson({
        'id': 8,
        'songKey': 'L2-01',
        'title': 'Title',
        'requiredLevel': 2,
        'requiredChordStage': 1,
        'accessTier': 'MEMBER',
      });
      expect(song.requiredLevel, 2);
      expect(song.requiredChordStage, 1);
      expect(song.accessTier, 'MEMBER');
      expect(song.copyWith(onlineStatus: 'PUBLISHED').requiredChordStage, 1);
      expect(song.toPayload().containsKey('requiredLevel'), isFalse);
      expect(song.toPayload().containsKey('requiredChordStage'), isFalse);
      expect(song.toPayload().containsKey('accessTier'), isFalse);
      expect(song.toPayload()['title'], 'Title');
    },
  );
}
