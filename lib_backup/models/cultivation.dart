/// 修仙境界枚举
enum Realm {
  lianQi,
  zhuJi,
  jinDan,
  yuanYing,
  chuQiao,
  fenShen,
  heTi,
  duJie,
  daCheng,
}

/// 修炼阶段枚举
enum Stage { qian, zhong, hou, yuanMan }

/// 获取境界对应主题色
int realmColor(int realmIndex) => switch (realmIndex) {
      0 => 0xFF90CAF9, // 练气 — 浅蓝
      1 => 0xFF66BB6A, // 筑基 — 翠绿
      2 => 0xFFFFD54F, // 金丹 — 金色
      3 => 0xFFFF8A65, // 元婴 — 赤橙
      4 => 0xFFCE93D8, // 出窍 — 紫色
      5 => 0xFF80DEEA, // 分神 — 青色
      6 => 0xFFF48FB1, // 合体 — 樱粉
      7 => 0xFFB39DDB, // 渡劫 — 深紫
      8 => 0xFFFFD700, // 大乘 — 纯金
      _ => 0xFF90CAF9,
    };
