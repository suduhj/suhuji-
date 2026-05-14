import 'dart:math';
import 'package:flutter/material.dart';
import 'cultivation_config.dart';

/// 运动类别
enum ExerciseCategory { cardio, burst, strength, endurance }

/// 动作标准度
enum FormQuality {
  perfect(1.0, '完美'),
  normal(0.8, '普通'),
  cheating(0.5, '借力/半程');

  final double value;
  final String label;
  const FormQuality(this.value, this.label);
}

/// 单条运动定义（静态配置）
class ExerciseDefinition {
  final String name;
  final ExerciseCategory category;
  final IconData icon;
  final double baseSpiritValue;
  final String unitLabel;
  final String description;

  /// 有氧竞速类：标准配速（分钟/单位距离）
  final double? standardPace;

  /// 高频爆发类：标准频次（次/分钟）
  final double? standardFrequency;

  const ExerciseDefinition({
    required this.name,
    required this.category,
    required this.icon,
    required this.baseSpiritValue,
    required this.unitLabel,
    required this.description,
    this.standardPace,
    this.standardFrequency,
  });

  /// 所有运动项目定义
  static const List<ExerciseDefinition> all = [
    // ---- 有氧竞速类 ----
    ExerciseDefinition(
      name: '跑步',
      category: ExerciseCategory.cardio,
      icon: Icons.directions_run,
      baseSpiritValue: 30,
      unitLabel: '公里',
      description: '30灵力/公里，标准配速8分钟/公里',
      standardPace: 8.0,
    ),
    ExerciseDefinition(
      name: '骑行',
      category: ExerciseCategory.cardio,
      icon: Icons.directions_bike,
      baseSpiritValue: 10,
      unitLabel: '公里',
      description: '10灵力/公里，标准配速3分钟/公里(20km/h)',
      standardPace: 3.0,
    ),
    ExerciseDefinition(
      name: '游泳',
      category: ExerciseCategory.cardio,
      icon: Icons.pool,
      baseSpiritValue: 40,
      unitLabel: '100米',
      description: '40灵力/100米，标准配速3分钟/100米',
      standardPace: 3.0,
    ),

    // ---- 高频爆发类 ----
    ExerciseDefinition(
      name: '跳绳',
      category: ExerciseCategory.burst,
      icon: Icons.fitness_center,
      baseSpiritValue: 5,
      unitLabel: '100次',
      description: '5灵力/100次，标准频次120次/分钟',
      standardFrequency: 120,
    ),

    // ---- 力量抗阻类 ----
    ExerciseDefinition(
      name: '引体向上',
      category: ExerciseCategory.strength,
      icon: Icons.fitness_center,
      baseSpiritValue: 50,
      unitLabel: '组(10次)',
      description: '50灵力/组(10次)',
    ),
    ExerciseDefinition(
      name: '卧推',
      category: ExerciseCategory.strength,
      icon: Icons.fitness_center,
      baseSpiritValue: 30,
      unitLabel: '组(10次)',
      description: '30灵力/组(10次)',
    ),
    ExerciseDefinition(
      name: '硬拉',
      category: ExerciseCategory.strength,
      icon: Icons.fitness_center,
      baseSpiritValue: 30,
      unitLabel: '组(10次)',
      description: '30灵力/组(10次)',
    ),
    ExerciseDefinition(
      name: '深蹲',
      category: ExerciseCategory.strength,
      icon: Icons.fitness_center,
      baseSpiritValue: 30,
      unitLabel: '组(10次)',
      description: '30灵力/组(10次)',
    ),
    ExerciseDefinition(
      name: '哑铃推举',
      category: ExerciseCategory.strength,
      icon: Icons.fitness_center,
      baseSpiritValue: 15,
      unitLabel: '组(10次)',
      description: '15灵力/组(10次)',
    ),
    ExerciseDefinition(
      name: '哑铃弯举',
      category: ExerciseCategory.strength,
      icon: Icons.fitness_center,
      baseSpiritValue: 10,
      unitLabel: '组(10次)',
      description: '10灵力/组(10次)',
    ),
    ExerciseDefinition(
      name: '俯卧撑',
      category: ExerciseCategory.strength,
      icon: Icons.fitness_center,
      baseSpiritValue: 15,
      unitLabel: '组(10次)',
      description: '15灵力/组(10次)',
    ),
    ExerciseDefinition(
      name: '仰卧起坐',
      category: ExerciseCategory.strength,
      icon: Icons.fitness_center,
      baseSpiritValue: 8,
      unitLabel: '组(10次)',
      description: '8灵力/组(10次)',
    ),

    // ---- 静力耐力类 ----
    ExerciseDefinition(
      name: '平板支撑',
      category: ExerciseCategory.endurance,
      icon: Icons.accessibility_new,
      baseSpiritValue: 20,
      unitLabel: '分钟',
      description: '20灵力/分钟',
    ),
  ];
}

/// 运动结算参数（一次运动的所有输入）
class ExerciseInput {
  final ExerciseDefinition exercise;

  /// 有氧类：距离（转换为标准单位后的值，跑步=公里，游泳=100米）
  final double distance;

  /// 有氧类：实际配速（分钟/单位），≤0 则使用标准配速
  final double actualPace;

  /// 爆发类：实际频次（次/分钟），≤0 则使用标准频次
  final double actualFrequency;

  /// 力量类：组数
  final int groups;

  /// 力量类：额外负重（公斤）
  final double extraWeight;

  /// 动作标准度
  final FormQuality formQuality;

  /// 耐力类：持续时间（分钟）
  final double durationMinutes;

  const ExerciseInput({
    required this.exercise,
    this.distance = 0,
    this.actualPace = 0,
    this.actualFrequency = 0,
    this.groups = 1,
    this.extraWeight = 0,
    this.formQuality = FormQuality.normal,
    this.durationMinutes = 0,
  });

  ExerciseInput copyWith({
    ExerciseDefinition? exercise,
    double? distance,
    double? actualPace,
    double? actualFrequency,
    int? groups,
    double? extraWeight,
    FormQuality? formQuality,
    double? durationMinutes,
  }) {
    return ExerciseInput(
      exercise: exercise ?? this.exercise,
      distance: distance ?? this.distance,
      actualPace: actualPace ?? this.actualPace,
      actualFrequency: actualFrequency ?? this.actualFrequency,
      groups: groups ?? this.groups,
      extraWeight: extraWeight ?? this.extraWeight,
      formQuality: formQuality ?? this.formQuality,
      durationMinutes: durationMinutes ?? this.durationMinutes,
    );
  }
}

/// 配速/时间转换工具
class TimeUtil {
  TimeUtil._();

  /// 时:分:秒 → 十进制分钟
  static double toDecimalMinutes(int hours, int minutes, int seconds) {
    return hours * 60.0 + minutes + seconds / 60.0;
  }

  /// 十进制分钟 → [时, 分, 秒]
  static List<int> fromDecimalMinutes(double decimal) {
    final totalSeconds = (decimal * 60).round();
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    return [h, m, s];
  }
}

/// 心魔劫：防作弊合理性验证
class AntiCheatValidator {
  AntiCheatValidator._();

  /// 验证运动输入是否合理。返回 null = 通过，返回错误信息 = 触发心魔
  static String? validate(ExerciseInput input) {
    final ex = input.exercise;

    switch (ex.category) {
      case ExerciseCategory.cardio:
        return _validateCardio(ex, input.distance, input.actualPace);

      case ExerciseCategory.burst:
        return _validateBurst(ex, input.actualFrequency);

      case ExerciseCategory.strength:
        return _validateStrength(ex, input.groups, input.extraWeight);

      case ExerciseCategory.endurance:
        return _validateEndurance(ex, input.durationMinutes);
    }
  }

  static String? _validateCardio(
      ExerciseDefinition ex, double distance, double actualPace) {
    if (distance <= 0) return null;

    // 距离检查
    final maxDist =
        CultivationConfig.cardioMaxDistance[ex.name] ?? double.infinity;
    if (distance > maxDist) {
      return '心魔入侵！单次${ex.name}距离（${distance.toStringAsFixed(1)}${ex.unitLabel}）超出凡人极限！';
    }

    // 配速检查（如果用户输入了配速）
    if (actualPace > 0) {
      final minPace = CultivationConfig.cardioMinPace[ex.name] ?? 1.0;
      if (actualPace < minPace) {
        final parts = TimeUtil.fromDecimalMinutes(actualPace);
        return '心魔入侵！${ex.name}配速（${parts[1]}分${parts[2]}秒/${ex.unitLabel}）超出凡人极限！';
      }
    }

    return null;
  }

  static String? _validateBurst(ExerciseDefinition ex, double frequency) {
    if (frequency <= 0) return null;
    if (frequency > CultivationConfig.burstMaxFrequency) {
      return '心魔入侵！${ex.name}频次（${frequency.toStringAsFixed(0)}次/分钟）超出凡人极限！';
    }
    return null;
  }

  static String? _validateStrength(
      ExerciseDefinition ex, int groups, double extraWeight) {
    if (groups > CultivationConfig.strengthMaxGroups) {
      return '心魔入侵！${ex.name}$groups组（共${groups * 10}次）超出凡人极限！';
    }
    if (extraWeight > CultivationConfig.strengthMaxWeight) {
      return '心魔入侵！额外负重${extraWeight.toStringAsFixed(0)}kg超出凡人极限！';
    }
    return null;
  }

  static String? _validateEndurance(ExerciseDefinition ex, double minutes) {
    if (minutes <= 0) return null;
    if (minutes > CultivationConfig.enduranceMaxDuration) {
      return '心魔入侵！${ex.name}持续${minutes.toStringAsFixed(0)}分钟超出凡人极限！';
    }
    return null;
  }
}

/// 运动灵力结算 —— 集中管理各运动类别的计算公式
class ExerciseCalculator {
  ExerciseCalculator._();

  /// 计算一次运动的基础灵力值（未经过边际递减）
  static double calculateBaseEnergy(ExerciseInput input) {
    final ex = input.exercise;

    switch (ex.category) {
      case ExerciseCategory.cardio:
        return _calcCardio(ex, input.distance, input.actualPace);

      case ExerciseCategory.burst:
        return _calcBurst(ex, input.actualFrequency);

      case ExerciseCategory.strength:
        return _calcStrength(ex, input.groups, input.extraWeight,
            input.formQuality.value, input.exercise.name);

      case ExerciseCategory.endurance:
        return _calcEndurance(ex, input.durationMinutes,
            input.formQuality.value);
    }
  }

  /// 有氧竞速类：基础值 × 距离 × (标准配速 / 实际配速)²
  /// 配速钳制：比值上限5.0（防止极小配速导致数值爆炸），配速下限2分钟/单位
  static double _calcCardio(
      ExerciseDefinition ex, double distance, double actualPace) {
    if (distance <= 0) return 0;
    double pace = actualPace > 0 ? actualPace : ex.standardPace!;
    pace = pace.clamp(2.0, 30.0); // 配速合法范围：2~30分钟/单位
    final ratio = (ex.standardPace! / pace).clamp(0.2, 5.0); // 比值钳制
    return ex.baseSpiritValue * distance * ratio * ratio;
  }

  /// 高频爆发类：基础值 × (实际频次 / 标准频次)^1.5
  /// 频次钳制：比值上限4.0（防止极小频次导致数值爆炸）
  static double _calcBurst(ExerciseDefinition ex, double actualFrequency) {
    final freq =
        actualFrequency > 0 ? actualFrequency : ex.standardFrequency!;
    final ratio = (freq / ex.standardFrequency!).clamp(0.1, 4.0); // 比值钳制
    return ex.baseSpiritValue * pow(ratio, 1.5);
  }

  /// 力量抗阻类：基础值 × 组数 × (1 + 额外负重/70kg) × 动作标准度 × 疲劳系数
  /// 疲劳递增系数：第1组1.0，每多1组+0.1 → 平均系数 = (1.0 + 1.0+0.1×(n-1)) / 2
  static double _calcStrength(ExerciseDefinition ex, int groups,
      double extraWeight, double formQuality, String exerciseName) {
    if (groups <= 0) return 0;
    final weightFactor = 1.0 + extraWeight / 70.0;

    // 疲劳递增：各组系数的平均值
    double totalFatigue = 0;
    for (int i = 0; i < groups; i++) {
      totalFatigue += 1.0 + i * 0.1;
    }
    final avgFatigue = totalFatigue / groups;

    return ex.baseSpiritValue *
        groups *
        weightFactor *
        formQuality *
        avgFatigue;
  }

  /// 静力耐力类：基础值 × 时长 × 动作标准度
  static double _calcEndurance(
      ExerciseDefinition ex, double durationMinutes, double formQuality) {
    if (durationMinutes <= 0) return 0;
    return ex.baseSpiritValue * durationMinutes * formQuality;
  }
}

/// 历史运动记录
class ExerciseRecord {
  final String exerciseName;
  final double baseEnergy;
  final int actualEnergy;
  final String summary;
  final DateTime timestamp;

  const ExerciseRecord({
    required this.exerciseName,
    required this.baseEnergy,
    required this.actualEnergy,
    required this.summary,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'exerciseName': exerciseName,
        'baseEnergy': baseEnergy,
        'actualEnergy': actualEnergy,
        'summary': summary,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ExerciseRecord.fromJson(Map<String, dynamic> json) => ExerciseRecord(
        exerciseName: json['exerciseName'] as String,
        baseEnergy: (json['baseEnergy'] as num).toDouble(),
        actualEnergy: json['actualEnergy'] as int,
        summary: json['summary'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}
