import '../models/exercise_config.dart';

class CategorySummary {
  final ExerciseCategory category;
  final String label;
  final int count;
  final int totalEnergy;

  const CategorySummary({
    required this.category,
    required this.label,
    required this.count,
    required this.totalEnergy,
  });
}

class DailyEnergy {
  final DateTime date;
  final int energy;

  const DailyEnergy({required this.date, required this.energy});
}

class ExerciseDist {
  final String exerciseName;
  final int count;
  final int totalEnergy;

  const ExerciseDist({
    required this.exerciseName,
    required this.count,
    required this.totalEnergy,
  });
}

class ExerciseStats {
  final List<ExerciseRecord> history;

  ExerciseStats(this.history);

  static final Map<String, ExerciseCategory> _categoryMap = {
    for (final d in ExerciseDefinition.all) d.name: d.category,
  };

  static const _categoryLabels = {
    ExerciseCategory.cardio: '有氧',
    ExerciseCategory.burst: '爆发',
    ExerciseCategory.strength: '力量',
    ExerciseCategory.endurance: '耐力',
  };

  int get totalWorkouts => history.where((r) => r.actualEnergy > 0).length;
  int get totalEnergy =>
      history.where((r) => r.actualEnergy > 0).fold(0, (sum, r) => sum + r.actualEnergy);

  /// 四类运动汇总（有氧/爆发/力量/耐力）
  List<CategorySummary> categorySummary() {
    final Map<ExerciseCategory, int> counts = {};
    final Map<ExerciseCategory, int> energies = {};
    for (final r in history) {
      if (r.actualEnergy <= 0) continue;
      final cat = _categoryMap[r.exerciseName] ?? ExerciseCategory.strength;
      counts[cat] = (counts[cat] ?? 0) + 1;
      energies[cat] = (energies[cat] ?? 0) + r.actualEnergy;
    }
    return [ExerciseCategory.cardio, ExerciseCategory.burst, ExerciseCategory.strength, ExerciseCategory.endurance]
        .map((cat) => CategorySummary(
              category: cat,
              label: _categoryLabels[cat]!,
              count: counts[cat] ?? 0,
              totalEnergy: energies[cat] ?? 0,
            ))
        .toList();
  }

  /// 最近 7 天每日灵力趋势
  List<DailyEnergy> dailyEnergyLast7Days() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final Map<DateTime, int> daily = {};
    for (final r in history) {
      final d = DateTime(r.timestamp.year, r.timestamp.month, r.timestamp.day);
      daily[d] = (daily[d] ?? 0) + r.actualEnergy;
    }
    final result = <DailyEnergy>[];
    for (int i = 6; i >= 0; i--) {
      final date = today.subtract(Duration(days: i));
      result.add(DailyEnergy(date: date, energy: daily[date] ?? 0));
    }
    return result;
  }

  /// 按运动项目分布（按能量降序）
  List<ExerciseDist> exerciseDistribution({int topN = 5}) {
    final Map<String, int> counts = {};
    final Map<String, int> energies = {};
    for (final r in history) {
      if (r.actualEnergy <= 0) continue;
      counts[r.exerciseName] = (counts[r.exerciseName] ?? 0) + 1;
      energies[r.exerciseName] = (energies[r.exerciseName] ?? 0) + r.actualEnergy;
    }
    final list = counts.keys
        .map((name) => ExerciseDist(
              exerciseName: name,
              count: counts[name]!,
              totalEnergy: energies[name]!,
            ))
        .toList()
      ..sort((a, b) => b.totalEnergy.compareTo(a.totalEnergy));
    return list.take(topN).toList();
  }
}
