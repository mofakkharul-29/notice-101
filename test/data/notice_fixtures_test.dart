import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/data/notice_fixtures.dart';
import 'package:notice_101/features/notices/domain/notice.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Notice> fixtures;

  setUpAll(() async {
    fixtures = await loadNoticeFixtures(rootBundle);
  });

  test('bundled asset path is assets/data/notices.json', () {
    expect(noticeFixturesAsset, 'assets/data/notices.json');
  });

  test('contains twelve notices with unique sequential ids', () {
    expect(fixtures, hasLength(12));
    expect(
      fixtures.map((n) => n.id),
      List.generate(12, (i) => 'n_${(i + 1).toString().padLeft(3, '0')}'),
    );
  });

  test('preserves the five supplied brief notices exactly', () {
    final byId = {for (final n in fixtures) n.id: n};

    expect(
      byId['n_001'],
      const Notice(
        id: 'n_001',
        category: 'classes',
        titleEn: 'Class rescheduled',
        titleBn: 'ক্লাসের সময় পরিবর্তন',
        bodyEn: "Tomorrow's Math class moves from 4 PM to 5 PM.",
        bodyBn: 'আগামীকালের গণিত ক্লাস বিকাল ৪টার বদলে ৫টায় হবে।',
        publishedAt: '09:45:00',
        isRead: false,
      ),
    );
    expect(
      byId['n_002'],
      const Notice(
        id: 'n_002',
        category: 'general',
        titleEn: 'Holiday notice',
        titleBn: 'ছুটির বিজ্ঞপ্তি',
        bodyEn: 'Classes will be off on Monday for the national holiday.',
        bodyBn: 'জাতীয় ছুটির কারণে সোমবার ক্লাস বন্ধ থাকবে।',
        publishedAt: '11:59:59',
        isRead: true,
      ),
    );
    expect(
      byId['n_003'],
      const Notice(
        id: 'n_003',
        category: 'exams',
        titleEn: 'Exam reminder',
        titleBn: 'পরীক্ষার অনুস্মারক',
        bodyEn:
            'Model Test 2 starts tomorrow at 10 AM. Be ready 10 minutes '
            'early.',
        bodyBn:
            'মডেল টেস্ট ২ আগামীকাল সকাল ১০টায় শুরু হবে। ১০ মিনিট আগে '
            'প্রস্তুত থাকুন।',
        publishedAt: '16:00:01',
        isRead: false,
      ),
    );
    expect(
      byId['n_004'],
      const Notice(
        id: 'n_004',
        category: 'general',
        titleEn: 'App update available',
        titleBn: 'অ্যাপের নতুন সংস্করণ এসেছে',
        bodyEn: 'Update the app to get the latest fixes and features.',
        bodyBn: 'সর্বশেষ ফিক্স ও ফিচার পেতে অ্যাপ আপডেট করুন।',
        publishedAt: '17:30:00',
        isRead: true,
      ),
    );
    expect(
      byId['n_005'],
      const Notice(
        id: 'n_005',
        category: 'classes',
        titleEn: 'Live class recording available',
        titleBn: 'লাইভ ক্লাসের রেকর্ডিং পাওয়া যাচ্ছে',
        bodyEn: "Yesterday's English class recording is now available.",
        bodyBn: 'গতকালের ইংরেজি ক্লাসের রেকর্ডিং এখন পাওয়া যাচ্ছে।',
        publishedAt: '19:00:00',
        isRead: true,
      ),
    );
  });

  test('every notice is fully bilingual with real Bangla text', () {
    final bengaliLetter = RegExp(r'[অ-হ]');
    final latinLetter = RegExp('[A-Za-z]');
    for (final n in fixtures) {
      for (final text in [n.titleEn, n.bodyEn]) {
        expect(text.trim(), isNotEmpty, reason: n.id);
        expect(latinLetter.hasMatch(text), isTrue, reason: n.id);
      }
      for (final text in [n.titleBn, n.bodyBn]) {
        expect(bengaliLetter.hasMatch(text), isTrue, reason: n.id);
        expect(latinLetter.hasMatch(text), isFalse, reason: n.id);
        expect(text.contains('�'), isFalse, reason: n.id);
      }
    }
  });

  test('uses known categories, provided time strings and mixed read state', () {
    final time = RegExp(r'^\d{2}:\d{2}:\d{2}$');
    for (final n in fixtures) {
      expect({'classes', 'general', 'exams'}, contains(n.category));
      expect(time.hasMatch(n.publishedAt), isTrue, reason: n.id);
    }
    expect(fixtures.where((n) => !n.isRead), hasLength(6));
  });
}
