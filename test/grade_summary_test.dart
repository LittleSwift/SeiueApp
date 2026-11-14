import 'package:flutter_test/flutter_test.dart';
import 'package:seiue_mac/subject_models.dart';

void main() {
  GradeReport report(String score, String maximum) => GradeReport(
    score: score,
    fullScore: '100',
    status: 'published',
    gainedScore: score,
    shouldGainedScore: maximum,
    entries: [],
  );

  test('published score pairs handle zero, missing and invalid scores', () {
    expect(report('81', '90').currentScoreRateText, '90.00%');
    expect(report('0', '100').currentScoreRateText, '0.00%');
    expect(report('105', '100').currentScoreRateText, '—');
    for (final pair in [
      ('—', '100'),
      ('A', '100'),
      ('1', '0'),
      ('1', '-10'),
      ('NaN', '100'),
      ('1', 'Infinity'),
    ]) {
      expect(report(pair.$1, pair.$2).currentScoreRate, isNull);
    }
  });

  test('official current maximum is not replaced by a hierarchy estimate', () {
    final report = GradeReport.fromJson(
      {
        'full_score': 100,
        'grade': {
          'student_real_score': 19.7,
          'gained_score': '19.7',
          'should_gained_score': '21',
          'gained_score_rate': '0.9380952380952381',
        },
        'items': [
          {'id': 'category', 'pid': 'root', 'full_score': 30},
          {'id': 'graded', 'pid': 'category', 'full_score': 70},
          {'id': 'future', 'pid': 'category', 'full_score': 30},
          {'id': 'later', 'pid': 'root', 'full_score': 70},
        ],
      },
      [
        {'item_id': 'graded', 'score': 65.6667},
      ],
    );
    expect(report.currentMaximumScore, 21);
    expect(report.currentScoreRateText, '93.81%');
    expect(
      const GradeReport(
        score: '0',
        fullScore: '100',
        status: '',
        entries: [],
      ).currentScoreRate,
      isNull,
    );
    expect(
      GradeReport.fromJson(
        {
          'grade': {'gained_score': '0', 'should_gained_score': '10'},
          'items': [
            {'id': 'zero', 'full_score': 10},
          ],
        },
        [
          {'item_id': 'zero', 'score': 0},
        ],
      ).currentMaximumScore,
      10,
    );
  });
}
