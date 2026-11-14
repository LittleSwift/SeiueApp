import 'package:flutter_test/flutter_test.dart';
import 'package:seiue_mac/subject_models.dart';

import 'fixtures/grade_rate_fixture.dart';

// The official Grade schema defines gained_score_rate as a ratio of the
// student's gained_score to their score if all published items were full marks:
// https://open.seiue.com/docs/v3/
// Item full_score alone cannot reconstruct avg/weighted_avg/top_n/addition.
void main() {
  test(
    'an average category must not inflate the rate from 90 to 180 percent',
    () {
      final report = averageGrade();
      expect(report.currentScoreRateText, '90.00%');
      expect(report.currentMaximumScore, 20);
    },
  );

  test(
    'the server rate wins over manual grade overrides and item estimates',
    () {
      final report = GradeReport.fromJson(
        {
          'full_score': '100',
          'grade': {
            'student_real_score': '100',
            'gained_score_rate': '0.9380952380952381',
          },
          'items': [
            {'id': 'one', 'full_score': '5'},
          ],
        },
        [
          {'item_id': 'one', 'score': '5'},
        ],
      );
      expect(report.currentScoreRateText, '93.81%');
      expect(report.currentMaximumScore, isNull);
    },
  );

  test(
    'missing server ratio uses the matching gained and should-gained pair',
    () {
      final report = GradeReport.fromJson({
        'full_score': '100',
        'grade': {
          'student_real_score': '100',
          'gained_score': '19.7',
          'should_gained_score': '21',
        },
      }, []);
      expect(report.currentScoreRateText, '93.81%');
      expect(report.currentMaximumScore, 21);
    },
  );

  test('zero and full marks preserve the documented fractional unit', () {
    for (final pair in [('0', '0.00%'), ('0.01', '1.00%'), ('1', '100.00%')]) {
      final report = GradeReport.fromJson({
        'grade': {'gained_score_rate': pair.$1},
      }, []);
      expect(report.currentScoreRateText, pair.$2);
    }
  });

  test(
    'missing summaries are not replaced with incompatible item arithmetic',
    () {
      final report = GradeReport.fromJson(
        {
          'full_score': '100',
          'grade': {'student_real_score': '18'},
          'items': [
            {'id': 'category', 'full_score': '20', 'compute_type': 'avg'},
            {'id': 'graded', 'pid': 'category', 'full_score': '10'},
            {'id': 'future', 'pid': 'category', 'full_score': '10'},
          ],
        },
        [
          {'item_id': 'graded', 'score': '9'},
        ],
      );
      expect(report.currentScoreRate, isNull);
    },
  );

  test('invalid rates never become plausible looking clamped percentages', () {
    for (final value in ['1.05', '93.8', '-0.1', 'NaN', 'Infinity', 'oops']) {
      final report = GradeReport.fromJson({
        'grade': {'gained_score_rate': value},
      }, []);
      expect(report.currentScoreRate, isNull, reason: value);
      expect(report.currentScoreRateText, '—');
    }
    for (final pair in [
      ('105', '100'),
      ('1', '0'),
      ('-1', '10'),
      ('1', 'NaN'),
    ]) {
      final report = GradeReport.fromJson({
        'grade': {'gained_score': pair.$1, 'should_gained_score': pair.$2},
      }, []);
      expect(report.currentScoreRate, isNull);
    }
  });

  test('server precision is retained until final percentage formatting', () {
    final report = GradeReport.fromJson({
      'grade': {'gained_score': '0.001', 'should_gained_score': '0.003'},
    }, []);
    expect(report.currentScoreRateText, '33.33%');
  });
}
