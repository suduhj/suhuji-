import 'dart:math';
import 'cultivation_config.dart';
import 'exercise_config.dart';

/// 境界+阶段定位信息
class RealmInfo {
  final int realmIndex;
  final int stageIndex;
  final String realmName;
  final String stageName;
  final String displayName;
  final int realmStartEnergy;
  final int realmQuota;
  final int stageStartInRealm;
  final int stageEndInRealm;
  final int energyToNextStage;
  final int energyToNextRealm;
  final double progressInRealm;
  final bool isMaxLevel;
  final int dailyCap;

  const RealmInfo({
    required this.realmIndex,
    required this.stageIndex,
    required this.realmName,
    required this.stageName,
    required this.displayName,
    required this.realmStartEnergy,
    required this.realmQuota,
    required this.stageStartInRealm,
    required this.stageEndInRealm,
    required this.energyToNextStage,
    required this.energyToNextRealm,
    required this.progressInRealm,
    required this.isMaxLevel,
    required this.dailyCap,
  });
}

/// 心魔劫触发信息
class HeartDemonResult {
  final bool triggered;
  final String message;
  final int penalty;

  const HeartDemonResult({
    required this.triggered,
    required this.message,
    required this.penalty,
  });

  static const passed = HeartDemonResult(triggered: false, message: '', penalty: 0);
}

/// 一次运动结算结果
class ExerciseResult {
  final double baseEnergy;
  final int actualEnergy;
  final int diminishedEnergy;
  final int todayBefore;
  final int todayAfter;
  final int totalAfter;
  final bool cappedByDailyLimit;
  final bool heartDemonTriggered;
  final String detail;

  const ExerciseResult({
    required this.baseEnergy,
    required this.actualEnergy,
    required this.diminishedEnergy,
    required this.todayBefore,
    required this.todayAfter,
    required this.totalAfter,
    required this.cappedByDailyLimit,
    required this.heartDemonTriggered,
    required this.detail,
  });
}

/// 道心通明信息
class StreakInfo {
  final int consecutiveDays;
  final double bonus;
  final int nextMilestone;
  final bool justUnlocked;

  const StreakInfo({
    required this.consecutiveDays,
    required this.bonus,
    required this.nextMilestone,
    required this.justUnlocked,
  });

  String get bonusPercent => '${(bonus * 100).toInt()}%';
  String get title => bonus >= 0.3 ? '道心通明·圆满' : bonus >= 0.2 ? '道心通明·贯通' : bonus >= 0.1 ? '道心通明·初悟' : '道心未明';
}

/// 修仙核心系统
class CultivationSystem {
  int totalSpiritEnergy;
  int todaySpiritEnergy;
  DateTime lastExerciseDate;
  double bodyWeight;
  List<ExerciseRecord> history;
  int consecutiveDays;
  double streakBonus;
  DateTime lastStreakDate;

  CultivationSystem({
    this.totalSpiritEnergy = 0,
    this.todaySpiritEnergy = 0,
    DateTime? lastExerciseDate,
    this.bodyWeight = 70.0,
    List<ExerciseRecord>? history,
    this.consecutiveDays = 0,
    this.streakBonus = 0,
    DateTime? lastStreakDate,
  })  : lastExerciseDate = lastExerciseDate ?? DateTime.now(),
        history = history ?? [],
        lastStreakDate = lastStreakDate ?? DateTime.now();

  // ==================== 每日重置 & 连续打卡 ====================

  /// 检查是否需要重置每日数据，同时更新连续打卡天数
  void checkAndResetDaily() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastDay = DateTime(lastExerciseDate.year, lastExerciseDate.month, lastExerciseDate.day);
    final lastStreakDay = DateTime(lastStreakDate.year, lastStreakDate.month, lastStreakDate.day);

    if (today.isAfter(lastDay)) {
      todaySpiritEnergy = 0;
    }

    // 连续打卡逻辑
    if (today.isAfter(lastStreakDay)) {
      final yesterday = today.subtract(const Duration(days: 1));
      if (lastStreakDay == yesterday) {
        // 昨天练过，今天继续 → 连续天数+1
        consecutiveDays++;
      } else if (lastStreakDay.isBefore(yesterday)) {
        // 中断超过1天 → 重置
        consecutiveDays = today.isAfter(lastDay) ? 1 : 0;
      }
      // 如果今天还未锻炼，不立即算入连续天数，在 performExercise 时再确认
      if (today.isAfter(lastDay)) {
        consecutiveDays = today.subtract(const Duration(days: 1)) == lastStreakDay
            ? consecutiveDays
            : 0;
      }
      lastStreakDate = today;
    }

    // 更新 streak 加成
    streakBonus = CultivationConfig.streakBonus(consecutiveDays);
    lastExerciseDate = now;
  }

  /// 获取道心通明状态
  StreakInfo getStreakInfo() {
    final bonus = streakBonus;
    final next = CultivationConfig.nextStreakMilestone(consecutiveDays);
    final prevBonus = CultivationConfig.streakBonus(consecutiveDays - 1);
    final justUnlocked = bonus > prevBonus && consecutiveDays > 0;
    return StreakInfo(
      consecutiveDays: consecutiveDays,
      bonus: bonus,
      nextMilestone: next,
      justUnlocked: justUnlocked,
    );
  }

  // ==================== 境界查询 ====================

  RealmInfo getCurrentRealmInfo() {
    final total = totalSpiritEnergy;
    int realmIdx = 0;
    for (int i = CultivationConfig.maxRealmIndex; i >= 0; i--) {
      if (total >= CultivationConfig.cumulativeForRealmStart(i)) {
        realmIdx = i;
        break;
      }
    }

    final realmStart = CultivationConfig.cumulativeForRealmStart(realmIdx);
    final quota = CultivationConfig.realmQuota(realmIdx);
    final progressInRealm = quota > 0 ? ((total - realmStart) / quota).clamp(0.0, 1.0) : 1.0;

    int stageIdx, stageStart, stageEnd;

    if (realmIdx >= CultivationConfig.maxRealmIndex && progressInRealm >= CultivationConfig.yuanManThreshold) {
      stageIdx = 3;
      stageStart = (quota * CultivationConfig.houThreshold).toInt();
      stageEnd = quota;
    } else if (progressInRealm < CultivationConfig.qianThreshold) {
      stageIdx = 0;
      stageStart = 0;
      stageEnd = (quota * CultivationConfig.qianThreshold).toInt();
    } else if (progressInRealm < CultivationConfig.zhongThreshold) {
      stageIdx = 1;
      stageStart = (quota * CultivationConfig.qianThreshold).toInt();
      stageEnd = (quota * CultivationConfig.zhongThreshold).toInt();
    } else if (progressInRealm < CultivationConfig.houThreshold) {
      stageIdx = 2;
      stageStart = (quota * CultivationConfig.zhongThreshold).toInt();
      stageEnd = (quota * CultivationConfig.houThreshold).toInt();
    } else {
      stageIdx = 3;
      stageStart = (quota * CultivationConfig.houThreshold).toInt();
      stageEnd = quota;
    }

    final isMaxLevel = realmIdx >= CultivationConfig.maxRealmIndex && stageIdx >= 3;

    final int energyToNextStage;
    if (isMaxLevel) {
      energyToNextStage = 0;
    } else {
      final nextStageThreshold = realmStart + stageEnd;
      energyToNextStage = max(0, nextStageThreshold - total);
    }

    final int energyToNextRealm;
    if (isMaxLevel) {
      energyToNextRealm = 0;
    } else {
      final nextRealmThreshold = CultivationConfig.cumulativeForRealmStart(realmIdx + 1);
      energyToNextRealm = max(0, nextRealmThreshold - total);
    }

    return RealmInfo(
      realmIndex: realmIdx,
      stageIndex: stageIdx,
      realmName: CultivationConfig.realmNames[realmIdx],
      stageName: CultivationConfig.stageNames[stageIdx],
      displayName: '${CultivationConfig.realmNames[realmIdx]}${CultivationConfig.stageNames[stageIdx]}',
      realmStartEnergy: realmStart,
      realmQuota: quota,
      stageStartInRealm: stageStart,
      stageEndInRealm: stageEnd,
      energyToNextStage: energyToNextStage,
      energyToNextRealm: energyToNextRealm,
      progressInRealm: progressInRealm,
      isMaxLevel: isMaxLevel,
      dailyCap: CultivationConfig.dailySpiritCap(realmIdx),
    );
  }

  // ==================== 运动结算 ====================

  /// 执行一次运动，返回结算结果
  ExerciseResult performExercise(ExerciseInput input) {
    // 1. 每日重置 & 连续打卡
    checkAndResetDaily();

    // 持续打卡：如果今天是新的一天（刚重置了todaySpiritEnergy），consecutiveDays已经在checkAndResetDaily中更新
    // 但需要确认：如果lastStreakDate已经被设置为今天，说明今天已打卡
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastStreakDay = DateTime(lastStreakDate.year, lastStreakDate.month, lastStreakDate.day);

    // 如果今天还没锻炼过（lastStreakDate < today），且之前连续，则今天算第一天锻炼
    if (lastStreakDay.isBefore(today)) {
      final yesterday = today.subtract(const Duration(days: 1));
      if (lastStreakDay == yesterday) {
        consecutiveDays++; // 延续昨天的连续
      } else {
        consecutiveDays = 1; // 重新开始
      }
      lastStreakDate = today;
      streakBonus = CultivationConfig.streakBonus(consecutiveDays);
    }

    // 2. 心魔劫检查
    final heartDemonMsg = AntiCheatValidator.validate(input);
    if (heartDemonMsg != null) {
      totalSpiritEnergy = max(0, totalSpiritEnergy - CultivationConfig.heartDemonPenalty);
      final record = ExerciseRecord(
        exerciseName: input.exercise.name,
        baseEnergy: 0,
        actualEnergy: -CultivationConfig.heartDemonPenalty,
        summary: heartDemonMsg,
        timestamp: DateTime.now(),
      );
      history.insert(0, record);
      if (history.length > 100) history.removeLast();

      return ExerciseResult(
        baseEnergy: 0,
        actualEnergy: -CultivationConfig.heartDemonPenalty,
        diminishedEnergy: 0,
        todayBefore: todaySpiritEnergy,
        todayAfter: todaySpiritEnergy,
        totalAfter: totalSpiritEnergy,
        cappedByDailyLimit: false,
        heartDemonTriggered: true,
        detail: '$heartDemonMsg\n走火入魔！扣除${CultivationConfig.heartDemonPenalty}点灵力！',
      );
    }

    // 3. 计算基础灵力（含道心通明加成）
    final rawBase = ExerciseCalculator.calculateBaseEnergy(input);
    if (rawBase <= 0) {
      return ExerciseResult(
        baseEnergy: 0, actualEnergy: 0, diminishedEnergy: 0,
        todayBefore: todaySpiritEnergy, todayAfter: todaySpiritEnergy,
        totalAfter: totalSpiritEnergy, cappedByDailyLimit: false,
        heartDemonTriggered: false, detail: '运动参数无效，未获得灵力',
      );
    }
    final baseEnergy = rawBase * (1.0 + streakBonus);

    // 4. 当前境界信息
    final realmInfo = getCurrentRealmInfo();
    final dailyCap = realmInfo.dailyCap;
    final capLabel = '${realmInfo.realmName}期每日上限$dailyCap';

    // 5. 已达上限 → 直接拒绝
    if (todaySpiritEnergy >= dailyCap) {
      final record = ExerciseRecord(
        exerciseName: input.exercise.name, baseEnergy: baseEnergy,
        actualEnergy: 0,
        summary: '今日经脉已达极限（$capLabel），请休养生息',
        timestamp: DateTime.now(),
      );
      history.insert(0, record);
      if (history.length > 100) history.removeLast();

      return ExerciseResult(
        baseEnergy: baseEnergy, actualEnergy: 0, diminishedEnergy: 0,
        todayBefore: todaySpiritEnergy, todayAfter: todaySpiritEnergy,
        totalAfter: totalSpiritEnergy, cappedByDailyLimit: true,
        heartDemonTriggered: false,
        detail: '今日经脉已达极限（$capLabel），请休养生息',
      );
    }

    // 6. 超额累进递减
    final diminishedEnergy = _applyDiminishingReturns(baseEnergy, todaySpiritEnergy);

    // 7. 上限检查（第二层）
    final capped = todaySpiritEnergy + diminishedEnergy > dailyCap;
    final int actualEnergy;
    if (capped) {
      actualEnergy = max(0, dailyCap - todaySpiritEnergy);
    } else {
      actualEnergy = diminishedEnergy;
    }

    // 8. 更新状态
    final todayBefore = todaySpiritEnergy;
    todaySpiritEnergy += actualEnergy;
    totalSpiritEnergy += actualEnergy;

    // 9. 记录历史
    final detailBuffer = StringBuffer();
    detailBuffer.write('基础灵力：${baseEnergy.toStringAsFixed(1)}');
    if (streakBonus > 0) {
      detailBuffer.write('（道心加成+${(streakBonus * 100).toInt()}%）');
    }
    if (diminishedEnergy != baseEnergy.round()) {
      detailBuffer.write('，递减后：$diminishedEnergy');
    }
    if (capped) {
      detailBuffer.write('（$capLabel，本次实得$actualEnergy）');
    }
    if (todaySpiritEnergy >= dailyCap) {
      detailBuffer.write('，今日经脉已达极限，请休养生息');
    }

    final record = ExerciseRecord(
      exerciseName: input.exercise.name, baseEnergy: baseEnergy,
      actualEnergy: actualEnergy, summary: detailBuffer.toString(),
      timestamp: DateTime.now(),
    );
    history.insert(0, record);
    if (history.length > 100) history.removeLast();

    return ExerciseResult(
      baseEnergy: baseEnergy, actualEnergy: actualEnergy,
      diminishedEnergy: diminishedEnergy, todayBefore: todayBefore,
      todayAfter: todaySpiritEnergy, totalAfter: totalSpiritEnergy,
      cappedByDailyLimit: capped, heartDemonTriggered: false,
      detail: detailBuffer.toString(),
    );
  }

  int _applyDiminishingReturns(double baseEnergy, int todayAccumulated) {
    double remaining = baseEnergy;
    double actual = 0;
    double accumulatorPosition = todayAccumulated.toDouble();

    for (final bracket in CultivationConfig.diminishingBrackets) {
      if (remaining <= 0) break;
      if (accumulatorPosition >= bracket.upperBound) continue;

      final effectiveStart = max(accumulatorPosition, bracket.lowerBound);
      final effectiveEnd = min(accumulatorPosition + remaining, bracket.upperBound);
      final amountInBracket = effectiveEnd - effectiveStart;

      if (amountInBracket > 0) {
        actual += amountInBracket * bracket.coefficient;
        remaining -= amountInBracket;
        accumulatorPosition += amountInBracket;
      }
    }
    return actual.round();
  }

  bool wouldBreakRealm(int energyGain) {
    if (energyGain <= 0) return false;
    final oldInfo = getCurrentRealmInfo();
    final tempSystem = CultivationSystem(
      totalSpiritEnergy: totalSpiritEnergy + energyGain,
      todaySpiritEnergy: todaySpiritEnergy,
    );
    final newInfo = tempSystem.getCurrentRealmInfo();
    return oldInfo.realmIndex != newInfo.realmIndex;
  }

  // ==================== 序列化 ====================

  Map<String, dynamic> toJson() => {
        'totalSpiritEnergy': totalSpiritEnergy,
        'todaySpiritEnergy': todaySpiritEnergy,
        'lastExerciseDate': lastExerciseDate.toIso8601String(),
        'bodyWeight': bodyWeight,
        'history': history.map((e) => e.toJson()).toList(),
        'consecutiveDays': consecutiveDays,
        'streakBonus': streakBonus,
        'lastStreakDate': lastStreakDate.toIso8601String(),
      };

  factory CultivationSystem.fromJson(Map<String, dynamic> json) {
    return CultivationSystem(
      totalSpiritEnergy: json['totalSpiritEnergy'] as int? ?? 0,
      todaySpiritEnergy: json['todaySpiritEnergy'] as int? ?? 0,
      lastExerciseDate: json['lastExerciseDate'] != null
          ? DateTime.parse(json['lastExerciseDate'] as String)
          : null,
      bodyWeight: (json['bodyWeight'] as num?)?.toDouble() ?? 70.0,
      history: (json['history'] as List<dynamic>?)
              ?.map((e) => ExerciseRecord.fromJson(e as Map<String, dynamic>))
              .toList() ?? [],
      consecutiveDays: json['consecutiveDays'] as int? ?? 0,
      streakBonus: (json['streakBonus'] as num?)?.toDouble() ?? 0,
      lastStreakDate: json['lastStreakDate'] != null
          ? DateTime.parse(json['lastStreakDate'] as String)
          : null,
    );
  }
}

String formatEnergy(int energy) {
  if (energy >= 100000000) {
    return '${(energy / 100000000).toStringAsFixed(2)}亿';
  }
  if (energy >= 10000) {
    return '${(energy / 10000).toStringAsFixed(1)}万';
  }
  return energy.toString();
}
