import 'dart:math';

/// 境界系统全局配置 —— 4倍指数增长定律
class CultivationConfig {
  CultivationConfig._();

  // ---- 境界基础参数 ----

  /// 练气期总灵力配额
  static const int baseRealmQuota = 1000;

  /// 境界增长倍率：下一境界配额 = 上一境界配额 × 4
  static const double realmGrowthRate = 4.0;

  /// 阶段百分比阈值
  static const double qianThreshold = 0.10;   // 前期：0% - 10%
  static const double zhongThreshold = 0.30;  // 中期：10% - 30%
  static const double houThreshold = 0.60;    // 后期：30% - 60%
  static const double yuanManThreshold = 1.00; // 圆满：60% - 100%

  /// 境界名称
  static const List<String> realmNames = [
    '练气', '筑基', '金丹', '元婴', '出窍', '分神', '合体', '渡劫', '大乘',
  ];

  /// 阶段名称
  static const List<String> stageNames = ['前期', '中期', '后期', '圆满'];

  /// 最大境界索引
  static const int maxRealmIndex = 8;

  // ---- 境界配额计算 ----

  /// 第 [realmIndex] 个境界的灵力配额（0=练气）
  static int realmQuota(int realmIndex) {
    return (baseRealmQuota * pow(realmGrowthRate, realmIndex)).toInt();
  }

  /// 到达第 [realmIndex] 个境界起点所需的累计灵力（等比数列求和）
  /// 公式：a × (r^n − 1) / (r − 1)，其中 a=1000, r=4
  static int cumulativeForRealmStart(int realmIndex) {
    if (realmIndex <= 0) return 0;
    return (baseRealmQuota *
            (pow(realmGrowthRate, realmIndex) - 1) /
            (realmGrowthRate - 1))
        .toInt();
  }

  /// 到达大乘圆满所需的总灵力
  static int get maxCumulativeEnergy =>
      cumulativeForRealmStart(maxRealmIndex) + realmQuota(maxRealmIndex);

  // ---- 每日灵力上限 ----

  /// 每日灵力上限（按境界）
  /// 练气1000、筑基1500、金丹2250、元婴及以上封顶3000
  static int dailySpiritCap(int realmIndex) {
    if (realmIndex <= 0) return 1000;
    if (realmIndex == 1) return 1500;
    if (realmIndex == 2) return 2250;
    return 3000;
  }

  // ---- 动作标准度 ----

  static const double perfectForm = 1.0;   // 完美
  static const double normalForm = 0.8;    // 普通
  static const double cheatingForm = 0.5;  // 借力/半程

  /// 校验并修正标准度到合法范围
  static double clampFormQuality(double value) {
    if (value.isNaN || value <= 0) return normalForm;
    return value.clamp(cheatingForm, perfectForm);
  }

  // ---- 边际收益递减区间（超额累进算法） ----

  static List<DiminishingBracket> get diminishingBrackets => const [
        DiminishingBracket(0, 1500, 1.0),
        DiminishingBracket(1500, 2500, 0.7),
        DiminishingBracket(2500, 3000, 0.5),
        DiminishingBracket(3000, double.infinity, 0.0),
      ];

  // ---- 道心通明：连续打卡奖励 ----

  /// 连续打卡里程碑及对应的永久收益加成
  static const Map<int, double> streakMilestones = {
    7: 0.10,    // 7天：+10%
    30: 0.20,   // 30天：累计+20%
    100: 0.30,  // 100天：累计+30%
  };

  /// 根据连续天数计算当前加成比例
  static double streakBonus(int consecutiveDays) {
    double bonus = 0;
    for (final entry in streakMilestones.entries) {
      if (consecutiveDays >= entry.key) {
        bonus = entry.value;
      }
    }
    return bonus;
  }

  /// 下一个可解锁的里程碑天数，没有则返回-1
  static int nextStreakMilestone(int consecutiveDays) {
    for (final entry in streakMilestones.entries) {
      if (consecutiveDays < entry.key) return entry.key;
    }
    return -1;
  }

  // ---- 心魔劫：反作弊参数 ----

  /// 心魔劫触发时扣除的灵力
  static const int heartDemonPenalty = 10;

  /// 有氧配速下限（分钟/单位），低于此值触发心魔
  static const Map<String, double> cardioMinPace = {
    '跑步': 2.5,   // 约2分30秒/公里（世界纪录级别）
    '骑行': 1.0,   // 1分钟/公里 = 60km/h
    '游泳': 1.0,   // 1分钟/100米（世界纪录~47秒，留余量）
  };

  /// 有氧单次最大距离（标准单位）
  static const Map<String, double> cardioMaxDistance = {
    '跑步': 42.2,   // 全程马拉松
    '骑行': 200.0,  // 200公里
    '游泳': 100.0,  // 10000米
  };

  /// 力量训练最大组数
  static const int strengthMaxGroups = 60;

  /// 力量训练最大额外负重（公斤）
  static const double strengthMaxWeight = 400;

  /// 爆发类最大频次（次/分钟）
  static const double burstMaxFrequency = 300;

  /// 耐力类最大时长（分钟）
  static const double enduranceMaxDuration = 60;
}

/// 边际收益递减区间定义
class DiminishingBracket {
  /// 区间下限（含）
  final double lowerBound;

  /// 区间上限（不含，最后一个为无穷大）
  final double upperBound;

  /// 收益系数
  final double coefficient;

  const DiminishingBracket(this.lowerBound, this.upperBound, this.coefficient);
}
