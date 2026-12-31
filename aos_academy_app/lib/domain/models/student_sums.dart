// AOS26: Strong and weak sums (AD-38, server D-95): a student's accuracy for
// each type of sum over their latest tests.

class SumType {
  const SumType({required this.typeWords, required this.right, required this.total, required this.percent});

  /// The server's words: "Add/sub", "Multiply", "Divide".
  final String typeWords;
  final int right;
  final int total;
  final double percent;
}

class StudentSums {
  const StudentSums({required this.tests, required this.types});

  /// How many of the latest tests these are from.
  final int tests;
  final List<SumType> types;

  factory StudentSums.fromJson(Map<String, dynamic> json) {
    final sums = json['sums'] as Map<String, dynamic>;
    int n(Object? v) => (v as num).toInt();
    return StudentSums(
      tests: n(sums['tests']),
      types: [
        for (final t in (sums['types'] as List).cast<Map<String, dynamic>>())
          SumType(
            typeWords: t['typeWords'] as String,
            right: n(t['right']),
            total: n(t['total']),
            percent: (t['percent'] as num).toDouble(),
          ),
      ],
    );
  }
}
