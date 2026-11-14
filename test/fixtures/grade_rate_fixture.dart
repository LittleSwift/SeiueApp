import 'package:seiue_mac/subject_models.dart';

// An average category with one published item and one future item. The server
// summary includes the category's full current budget, while the old client
// incorrectly halved it again and turned 90% into 180%.
GradeReport averageGrade() => GradeReport.fromJson(
  {
    'full_score': '100',
    'grade': {
      'student_real_score': '18',
      'gained_score': '18',
      'should_gained_score': '20',
      'gained_score_rate': '0.9',
    },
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
