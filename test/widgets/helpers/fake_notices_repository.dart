import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';

/// FAKE repository for widget tests only. It is NOT the shipped mock data
/// source; it implements the domain contract in memory with injectable
/// delays so the real generated controller can be driven deterministically.
class FakeNoticesRepository implements NoticesRepository {
  FakeNoticesRepository({
    List<Notice>? notices,
    this.fetchDelay = Duration.zero,
    this.saveDelay = Duration.zero,
  }) : _fixtures = List.unmodifiable(notices ?? sampleNotices()),
       _notices = [...(notices ?? sampleNotices())];

  final List<Notice> _fixtures;
  List<Notice> _notices;
  Duration fetchDelay;
  Duration saveDelay;

  NoticeFailureKind loadFailureKind = NoticeFailureKind.load;
  NoticeFailureKind saveFailureKind = NoticeFailureKind.save;

  bool _failNextLoad = false;
  bool _failNextSave = false;
  int fetchCalls = 0;
  int markReadCalls = 0;
  int markAllReadCalls = 0;

  @override
  bool emptyResponse = false;

  List<Notice> get stored => List.unmodifiable(_notices);

  @override
  Future<List<Notice>> fetchNotices({bool unreadOnly = false}) async {
    fetchCalls++;
    await Future<void>.delayed(fetchDelay);
    if (_failNextLoad) {
      _failNextLoad = false;
      throw NoticeFailure(loadFailureKind);
    }
    if (emptyResponse) return const [];
    return [
      for (final notice in _notices)
        if (!unreadOnly || !notice.isRead) notice,
    ];
  }

  @override
  Future<void> markRead(String id) async {
    markReadCalls++;
    await Future<void>.delayed(saveDelay);
    _throwIfSaveFails();
    _notices = [
      for (final n in _notices) n.id == id ? n.copyWith(isRead: true) : n,
    ];
  }

  @override
  Future<void> markAllRead() async {
    markAllReadCalls++;
    await Future<void>.delayed(saveDelay);
    _throwIfSaveFails();
    _notices = [for (final n in _notices) n.copyWith(isRead: true)];
  }

  @override
  Future<void> reset() async {
    _notices = [..._fixtures];
    emptyResponse = false;
    _failNextLoad = false;
    _failNextSave = false;
  }

  @override
  void failNextLoad() => _failNextLoad = true;

  @override
  void failNextSave() => _failNextSave = true;

  void _throwIfSaveFails() {
    if (_failNextSave) {
      _failNextSave = false;
      throw NoticeFailure(saveFailureKind);
    }
  }
}

/// Four FAKE notices (three unread). Text is test data, not app fixtures.
// Not const: the contract does not promise a const Freezed constructor.
List<Notice> sampleNotices() => [
  Notice(
    id: 'n_001',
    category: 'exam',
    titleEn: 'Midterm exam schedule published',
    titleBn: 'মধ্যবর্তী পরীক্ষার সময়সূচি প্রকাশিত',
    bodyEn: 'The midterm timetable is now on the board outside room 101.',
    bodyBn: 'মধ্যবর্তী পরীক্ষার সময়সূচি এখন ১০১ নম্বর কক্ষের বাইরে।',
    publishedAt: '2026-12-10T09:30:00Z',
    isRead: false,
  ),
  Notice(
    id: 'n_002',
    category: 'event',
    titleEn: 'Science fair registration open',
    titleBn: 'বিজ্ঞান মেলার নিবন্ধন চলছে',
    bodyEn: 'Teams of up to three can register with the science office.',
    bodyBn: 'সর্বোচ্চ তিনজনের দল বিজ্ঞান অফিসে নিবন্ধন করতে পারবে।',
    publishedAt: '2026-12-09T14:00:00Z',
    isRead: false,
  ),
  Notice(
    id: 'n_003',
    category: 'library',
    titleEn: 'Library hours extended',
    titleBn: 'গ্রন্থাগারের সময় বাড়ানো হয়েছে',
    bodyEn: 'The library stays open until 8 pm during exam weeks.',
    bodyBn: 'পরীক্ষার সপ্তাহে গ্রন্থাগার রাত ৮টা পর্যন্ত খোলা থাকবে।',
    publishedAt: '2026-12-08T08:15:00Z',
    isRead: true,
  ),
  Notice(
    id: 'n_004',
    category: 'general',
    titleEn: 'Campus Wi-Fi maintenance',
    titleBn: 'ক্যাম্পাস ওয়াই-ফাই রক্ষণাবেক্ষণ',
    bodyEn: 'Wi-Fi will be unavailable on Saturday morning.',
    bodyBn: 'শনিবার সকালে ওয়াই-ফাই বন্ধ থাকবে।',
    publishedAt: '2026-12-07T11:45:00Z',
    isRead: false,
  ),
];
