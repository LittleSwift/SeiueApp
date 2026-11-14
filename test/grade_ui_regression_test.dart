import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seiue_mac/controller.dart';
import 'package:seiue_mac/main.dart';
import 'package:seiue_mac/subject_models.dart';

import 'fixtures/grade_rate_fixture.dart';

// Include the empty personal/attendance rows visible in the reported bug,
// both at the root and inside a weighted group.
GradeReport mixedReport() => GradeReport.fromJson(
  {
    'full_score': 100,
    'grade': {
      'student_real_score': 19.7,
      'gained_score': '19.7',
      'should_gained_score': '21',
      'gained_score_rate': '0.9380952380952381',
      'gained_rank': 3,
      'gained_rank_base': 28,
    },
    'items': [
      {'id': 'personal', 'name': '个性化评价'},
      {'id': 'attendance', 'name': '课程考勤（Attendance）'},
      {'id': 'category', 'pid': 'root', 'full_score': 30, 'type': 'dimension'},
      {
        'id': 'weekly',
        'pid': 'category',
        'full_score': 30,
        'type': 'dimension',
      },
      {'id': 'empty', 'pid': 'weekly'},
      {'id': 'graded', 'pid': 'weekly', 'full_score': 70},
      {'id': 'future', 'pid': 'weekly', 'full_score': 30},
      {'id': 'later', 'pid': 'root', 'full_score': 70},
    ],
  },
  [
    {'item_id': 'graded', 'score': 65.6667},
  ],
);

void main() {
  test('empty informational rows do not erase the graded maximum', () {
    final report = mixedReport();
    expect(report.currentMaximumScore, 21);
    expect(report.currentScoreRateText, '93.81%');
  });

  test('missing maximum for an actual numeric grade remains unknown', () {
    final report = GradeReport.fromJson(
      {
        'grade': {'score': 5},
        'items': [
          {'id': 'known', 'full_score': 10},
          {'id': 'unknown'},
        ],
      },
      [
        {'item_id': 'known', 'score': 5},
        {'item_id': 'unknown', 'score': 2},
      ],
    );
    expect(report.currentScoreRate, isNull);
  });

  testWidgets('grade page shows percentage alongside blank assessment rows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = CampusController()..booting = false;
    c.enterDemo();
    await tester.pumpWidget(SeiueApp(controller: c));
    c.selectSubject(c.subjects.first);
    await tester.pumpAndSettle();
    c.subjectSection.data = mixedReport();
    c.navigate(Destination.subjects);
    await tester.pumpAndSettle();
    expect(find.text('93.81%'), findsOneWidget);
    expect(find.text('当前可得满分 21'), findsOneWidget);
    expect(find.text('第 3 名'), findsOneWidget);
    expect(find.text('已发布成绩 · 28 人参与排名'), findsOneWidget);
    expect(find.text('个性化评价'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });

  testWidgets('average grade page shows official 90 percent, not 180 percent', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = CampusController()..booting = false;
    c.enterDemo();
    await tester.pumpWidget(SeiueApp(controller: c));
    c.selectSubject(c.subjects.first);
    await tester.pumpAndSettle();
    c.subjectSection.data = averageGrade();
    c.navigate(Destination.subjects);
    await tester.pumpAndSettle();
    expect(find.text('90.00%'), findsOneWidget);
    expect(find.text('180.00%'), findsNothing);
    expect(find.text('100.00%'), findsNothing);
    expect(find.text('当前可得满分 20'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });

  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    for (final scenario in [
      'summary-only',
      'rank-only',
      'unavailable',
      'empty',
    ]) {
      testWidgets('grade summary $scenario at narrow width in ${theme.name}', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(800, 600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final c = CampusController()..booting = false;
        c.setTheme(theme);
        c.enterDemo();
        c.selectedSubject = c.subjects.first;
        c.subjectSection.data = GradeReport.fromJson({
          'full_score': 100,
          'grade': switch (scenario) {
            'summary-only' => {
              'gained_score_rate': '0.9',
              'should_gained_score': '20',
              'gained_rank': 3,
              'gained_rank_base': 28,
            },
            'rank-only' => {'rank': 5},
            'unavailable' => {
              'student_real_score': 18,
              'gained_rank': 3,
              'gained_rank_base': 28,
              'hidden': true,
            },
            _ => <String, dynamic>{},
          },
        }, []);
        c.navigate(Destination.subjects);
        await tester.pumpWidget(SeiueApp(controller: c));
        await tester.pumpAndSettle();
        switch (scenario) {
          case 'summary-only':
            expect(find.text('90.00%'), findsOneWidget);
            expect(find.text('当前可得满分 20'), findsOneWidget);
            expect(find.text('第 3 名'), findsOneWidget);
            expect(find.text('暂无成绩'), findsNothing);
          case 'rank-only':
            expect(find.text('第 5 名'), findsOneWidget);
            expect(find.text('总成绩'), findsNWidgets(2));
            expect(find.text('暂无成绩'), findsNothing);
          case 'unavailable':
            expect(find.text('暂无可用的已发布成绩得分率'), findsOneWidget);
            expect(find.text('暂未提供'), findsOneWidget);
            expect(find.text('第 3 名'), findsNothing);
          case 'empty':
            expect(find.text('暂无成绩'), findsOneWidget);
            expect(find.text('当前得分率'), findsNothing);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        c.dispose();
      });
    }
  }
}
