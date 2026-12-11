import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/domain/notice.dart';

void main() {
  const json = <String, Object?>{
    'id': 'n_001',
    'category': 'classes',
    'title_en': 'Class rescheduled',
    'title_bn': 'ক্লাসের সময় পরিবর্তন',
    'body_en': "Tomorrow's Math class moves from 4 PM to 5 PM.",
    'body_bn': 'আগামীকালের গণিত ক্লাস বিকাল ৪টার বদলে ৫টায় হবে।',
    'published_at': '09:45:00',
    'is_read': false,
  };

  group('Notice', () {
    test('parses snake_case JSON without fabricating a date', () {
      final notice = Notice.fromJson(json);

      expect(notice.id, 'n_001');
      expect(notice.category, 'classes');
      expect(notice.titleEn, 'Class rescheduled');
      expect(notice.titleBn, 'ক্লাসের সময় পরিবর্তন');
      expect(notice.bodyEn, "Tomorrow's Math class moves from 4 PM to 5 PM.");
      expect(notice.bodyBn, 'আগামীকালের গণিত ক্লাস বিকাল ৪টার বদলে ৫টায় হবে।');
      expect(notice.publishedAt, '09:45:00');
      expect(notice.isRead, isFalse);
    });

    test('round-trips to the same snake_case JSON', () {
      expect(Notice.fromJson(json).toJson(), json);
    });

    test('is immutable value with copyWith and equality', () {
      final notice = Notice.fromJson(json);
      final read = notice.copyWith(isRead: true);

      expect(read.isRead, isTrue);
      expect(notice.isRead, isFalse);
      expect(read, Notice.fromJson({...json, 'is_read': true}));
      expect(
        read.hashCode,
        Notice.fromJson({...json, 'is_read': true}).hashCode,
      );
    });
  });
}
