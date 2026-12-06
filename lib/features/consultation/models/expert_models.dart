typedef ExpertRow = Map<String, dynamic>;

double number(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
String dayKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class ExpertPatient {
  ExpertPatient({
    required this.student,
    required this.profile,
    required this.sessions,
  });
  final ExpertRow student;
  final ExpertRow profile;
  final List<ExpertRow> sessions;
  String get id => student['id'] as String;
  String get name => profile['nama_lengkap'] as String? ?? 'Mahasiswa';
  String get nrp => student['nrp'] as String? ?? '-';
  ExpertRow get latest => sessions.first;
  ExpertRow? get resume => latest['resume'] as ExpertRow?;
  bool get needsResume => sessions.any(
    (s) =>
        s['status'] == 'selesai' &&
        (s['resume'] as ExpertRow?)?['status'] != 'terbit',
  );
  bool get published => resume?['status'] == 'terbit';
  ExpertRow get actionable => sessions.firstWhere(
    (s) =>
        s['status'] == 'selesai' &&
        (s['resume'] as ExpertRow?)?['status'] != 'terbit',
    orElse: () => latest,
  );
}

class DiarySummary {
  DiarySummary(List<ExpertRow> entries, DateTime end) {
    final last = DateTime(end.year, end.month, end.day);
    days = List.generate(7, (i) => last.subtract(Duration(days: 6 - i)));
    calories = List.filled(7, 0);
    for (final row in entries) {
      final index = days.indexWhere((d) => dayKey(d) == row['tanggal']);
      if (index < 0) continue;
      calories[index] += number(row['kalori']);
      carbs += number(row['karbo_g']);
      protein += number(row['protein_g']);
      fat += number(row['lemak_g']);
    }
    carbs /= 7;
    protein /= 7;
    fat /= 7;
  }
  late final List<DateTime> days;
  late final List<double> calories;
  double carbs = 0, protein = 0, fat = 0;
  double get average => calories.fold(0.0, (a, b) => a + b) / 7;
  double share(double grams, int energy) {
    final total = carbs * 4 + protein * 4 + fat * 9;
    return total == 0 ? 0 : grams * energy / total;
  }
}

class PatientDetail {
  PatientDetail(
    this.patient,
    this.diary,
    this.allergies, {
    this.restrictions = const [],
  });
  final ExpertPatient patient;
  final DiarySummary diary;
  final List<String> allergies;
  final List<String> restrictions;
}

class ResumeInput {
  ResumeInput({
    required this.evaluation,
    required this.diet,
    required this.days,
  });
  final String evaluation, diet;
  final int days;
  void validate() {
    if (evaluation.trim().isEmpty ||
        diet.trim().isEmpty ||
        days < 1 ||
        days > 90) {
      throw StateError(
        'Isi evaluasi, rencana diet, dan evaluasi lanjutan 1–90 hari.',
      );
    }
  }

  ExpertRow toRow() => {
    'evaluasi_food_diary': evaluation.trim(),
    'rencana_diet': diet.trim(),
    'evaluasi_lanjutan_hari': days,
  };
}
