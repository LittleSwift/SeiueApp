import 'package:flutter_test/flutter_test.dart';
import 'package:seiue_mac/subject_models.dart';

void main() {
  GradeReport grade(Map<String, dynamic> summary) =>
      GradeReport.fromJson({'grade': summary}, []);
  test('within-class published rank takes priority over course-wide rank', () {
    final rank = grade({
      'gained_rank': 3,
      'gained_rank_base': 28,
      'rank': 5,
      'rank_base': 28,
      'gained_course_rank': 40,
      'gained_course_rank_base': 240,
    }).classRank!;
    expect(rank.label, '第 3 名');
    expect(rank.total, 28);
    expect(rank.publishedOnly, isTrue);
    expect(rank.detail, '已发布成绩 · 28 人参与排名');
  });
  test('official total rank is used when a published rank is absent', () {
    final rank = grade({'rank': '5', 'rank_base': '28'}).classRank!;
    expect(rank.position, 5);
    expect(rank.publishedOnly, isFalse);
  });
  test(
    'percentile and course-wide rankings never become exact class positions',
    () {
      expect(grade({'rank_percent': 10, 'rank_base': 300}).classRank, isNull);
      expect(
        grade({'course_rank': 10, 'course_rank_base': 300}).classRank,
        isNull,
      );
      expect(
        grade({'gained_rank': 2, 'gained_rank_base': 30, 'hidden': true})
            .classRank,
        isNull,
      );
    },
  );
  test(
    'rank bases must match their own source; invalid ranks stay unavailable',
    () {
      final rank = grade({'gained_rank': 3, 'rank_base': 100}).classRank!;
      expect(rank.position, 3);
      expect(rank.total, isNull);
      for (final fields in [
        {'rank': 0, 'rank_base': 30},
        {'rank': -1},
        {'rank': 31, 'rank_base': 30},
        {'rank': '2.5'},
        {'rank': 3, 'rank_base': 0},
      ]) {
        expect(grade(fields).classRank, isNull);
      }
    },
  );
}
