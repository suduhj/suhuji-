import 'dart:convert';
import 'package:flutter/material.dart';
import '../main.dart';
import '../models/cultivation.dart' as cult;
import '../models/cultivation_config.dart';
import '../models/cultivation_system.dart';
import '../models/exercise_config.dart';
import '../utils/local_storage.dart';
import 'exercise_screen.dart';
import 'breakthrough_screen.dart';
import 'admin_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  final CultivationSystem _system = CultivationSystem();
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    // 从其他页面返回时自动刷新数据
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final storage = LocalStorage();
    final jsonStr = storage.getStringSync('cultivation_data');
    if (jsonStr != null) {
      try {
        final json = jsonDecode(jsonStr) as Map<String, dynamic>;
        final loaded = CultivationSystem.fromJson(json);
        _system.totalSpiritEnergy = loaded.totalSpiritEnergy;
        _system.todaySpiritEnergy = loaded.todaySpiritEnergy;
        _system.lastExerciseDate = loaded.lastExerciseDate;
        _system.bodyWeight = loaded.bodyWeight;
        _system.history = loaded.history;
        _system.consecutiveDays = loaded.consecutiveDays;
        _system.streakBonus = loaded.streakBonus;
        _system.lastStreakDate = loaded.lastStreakDate;
      } catch (_) {}
    }
    _system.checkAndResetDaily();
    setState(() => _loaded = true);
  }

  Future<void> _saveData() async {
    final storage = LocalStorage();
    await storage.setString('cultivation_data', jsonEncode(_system.toJson()));
  }

  Future<void> _handleExercise(ExerciseInput input) async {
    final oldInfo = _system.getCurrentRealmInfo();
    final result = _system.performExercise(input);

    // 立即刷新 UI，不等异步保存
    setState(() {});

    // 异步持久化（不阻塞 UI 刷新）
    await _saveData();

    if (!mounted) return;

    // 心魔入侵弹窗
    if (result.heartDemonTriggered) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF1A0A0A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Colors.red, width: 1.5),
          ),
          title: const Row(
            children: [
              Icon(Icons.dangerous, color: Colors.red, size: 28),
              SizedBox(width: 8),
              Text('心魔入侵！', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(result.detail,
              style: const TextStyle(color: Colors.white70, fontSize: 14)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('承受业果', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
      if (mounted) setState(() {});
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('+${result.actualEnergy} 灵力 —— ${input.exercise.name}'),
        backgroundColor: result.cappedByDailyLimit
            ? Colors.orange.withValues(alpha: 0.9)
            : Colors.amber.withValues(alpha: 0.9),
        duration: const Duration(seconds: 2),
      ),
    );

    final newInfo = _system.getCurrentRealmInfo();
    if (oldInfo.realmIndex != newInfo.realmIndex) {
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => BreakthroughScreen(
          oldRealmIndex: oldInfo.realmIndex,
          newInfo: newInfo,
          totalSpiritEnergy: _system.totalSpiritEnergy,
        ),
      ));
    }

    if (mounted) setState(() {});
  }

  Color _themeColor(RealmInfo info) => Color(cult.realmColor(info.realmIndex));

  String _nextStageName(RealmInfo info) {
    if (info.isMaxLevel) return '';
    final n = info.stageIndex + 1;
    if (n > 3) return '${CultivationConfig.realmNames[info.realmIndex + 1]}前期';
    return CultivationConfig.stageNames[n];
  }

  String _nextRealmName(RealmInfo info) {
    if (info.isMaxLevel) return '';
    return CultivationConfig.realmNames[info.realmIndex + 1];
  }

  Future<void> _openAdmin() async {
    final pwCtrl = TextEditingController();
    String? errorMsg;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1A0A2E),
          title: const Text('管理员验证', style: TextStyle(color: Colors.deepPurple)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pwCtrl,
                obscureText: true,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: '请输入管理密码',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.06),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.deepPurple),
                  ),
                ),
                onSubmitted: (_) {
                  if (pwCtrl.text == '12123') {
                    Navigator.pop(ctx, true);
                  } else {
                    setDialogState(() => errorMsg = '密码错误，请重试');
                    pwCtrl.clear();
                  }
                },
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(errorMsg!, style: const TextStyle(color: Colors.red, fontSize: 13)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消', style: TextStyle(color: Colors.white38)),
            ),
            TextButton(
              onPressed: () {
                if (pwCtrl.text == '12123') {
                  Navigator.pop(ctx, true);
                } else {
                  setDialogState(() => errorMsg = '密码错误，请重试');
                  pwCtrl.clear();
                }
              },
              child: const Text('确认', style: TextStyle(color: Colors.deepPurple)),
            ),
          ],
        ),
      ),
    );
    pwCtrl.dispose();
    if (ok != true || !mounted) return;

    final oldInfo = _system.getCurrentRealmInfo();
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => AdminScreen(system: _system),
    ));
    await _saveData();

    if (!mounted) return;
    setState(() {});

    // 管理面板改动可能触发突破 → 播放渡劫动画
    final newInfo = _system.getCurrentRealmInfo();
    if (oldInfo.realmIndex != newInfo.realmIndex) {
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => BreakthroughScreen(
          oldRealmIndex: oldInfo.realmIndex,
          newInfo: newInfo,
          totalSpiritEnergy: _system.totalSpiritEnergy,
        ),
      ));
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final info = _system.getCurrentRealmInfo();
    final tc = _themeColor(info);
    final streak = _system.getStreakInfo();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0A2E), Color(0xFF0D0D0D)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(tc),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      _buildRealmCard(info, tc),
                      const SizedBox(height: 12),
                      _buildStreakCard(streak, tc),
                      const SizedBox(height: 12),
                      _buildEnergyCard(info, tc),
                      const SizedBox(height: 16),
                      _buildHistorySection(tc),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildExerciseButton(tc),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  // ========== Header ==========

  Widget _buildHeader(Color tc) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('运动修仙',
                  style: TextStyle(color: tc, fontSize: 14, letterSpacing: 2)),
              GestureDetector(
                onLongPress: _openAdmin,
                child: const Text('运动修仙',
                    style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: tc.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tc.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome, color: tc, size: 16),
                const SizedBox(width: 6),
                Text(formatEnergy(_system.totalSpiritEnergy),
                    style: TextStyle(color: tc, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ========== Realm Card ==========

  Widget _buildRealmCard(RealmInfo info, Color tc) {
    return Card(
      color: tc.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: tc.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [tc.withValues(alpha: 0.4), tc.withValues(alpha: 0.05)]),
                border: Border.all(color: tc.withValues(alpha: 0.5), width: 2),
              ),
              child: Icon(Icons.auto_awesome, color: tc, size: 36),
            ),
            const SizedBox(height: 16),
            Text(info.displayName,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: tc, letterSpacing: 4)),
            const SizedBox(height: 4),
            Text('${info.realmName}境',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13)),
            const SizedBox(height: 20),
            if (!info.isMaxLevel) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: info.progressInRealm, minHeight: 10,
                  backgroundColor: tc.withValues(alpha: 0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(tc),
                ),
              ),
              const SizedBox(height: 10),
              Column(children: [
                Row(children: [
                  Text('${info.stageName}阶段进度：',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12)),
                  Text('${formatEnergy(_system.totalSpiritEnergy - info.realmStartEnergy - info.stageStartInRealm)} / ${formatEnergy(info.stageEndInRealm - info.stageStartInRealm)}',
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ]),
                const SizedBox(height: 6),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(info.isMaxLevel ? '已达巅峰' : '距突破到${_nextStageName(info)}还需 ${formatEnergy(info.energyToNextStage)}',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13)),
                  Text(info.isMaxLevel ? '' : '突破${info.realmName}→${_nextRealmName(info)}还需 ${formatEnergy(info.energyToNextRealm)}',
                      style: TextStyle(color: tc.withValues(alpha: 0.7), fontSize: 13)),
                ]),
              ]),
            ] else
              Text('已达修仙之巅，大道已成', style: TextStyle(color: tc, fontSize: 16)),
          ],
        ),
      ),
    );
  }

  // ========== Streak Card ==========

  Widget _buildStreakCard(StreakInfo streak, Color tc) {
    if (streak.consecutiveDays <= 0) {
      return Card(
        color: tc.withValues(alpha: 0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: tc.withValues(alpha: 0.1)),
        ),
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: Row(children: [
            Icon(Icons.local_fire_department, color: Colors.white24, size: 20),
            SizedBox(width: 8),
            Text('尚未开始连续修炼', style: TextStyle(color: Colors.white38, fontSize: 13)),
            Spacer(),
            Text('连续7天解锁+10%收益', style: TextStyle(color: Colors.white24, fontSize: 11)),
          ]),
        ),
      );
    }

    final nextText = streak.nextMilestone > 0
        ? ' 距${streak.nextMilestone}天还差${streak.nextMilestone - streak.consecutiveDays}天'
        : ' 已达最高加成';
    final unlockedHint = streak.justUnlocked ? ' 【新解锁！】' : '';

    return Card(
      color: tc.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: tc.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Icon(Icons.local_fire_department, color: streak.bonus > 0 ? Colors.orange : Colors.white38, size: 22),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(streak.title + unlockedHint,
                style: TextStyle(color: streak.bonus > 0 ? Colors.orange : Colors.white60, fontSize: 14, fontWeight: FontWeight.w600)),
            Text('连续修炼 ${streak.consecutiveDays} 天 · 永久收益 +${streak.bonusPercent}$nextText',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11)),
          ]),
        ]),
      ),
    );
  }

  // ========== Energy Card ==========

  Widget _buildEnergyCard(RealmInfo info, Color tc) {
    final todayPercent = info.dailyCap > 0
        ? (_system.todaySpiritEnergy / info.dailyCap).clamp(0.0, 1.0) : 0.0;
    final atCap = todayPercent >= 1.0;

    return Card(
      color: tc.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tc.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            Icon(Icons.bolt, color: tc),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('总灵力', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12)),
              Text(formatEnergy(_system.totalSpiritEnergy),
                  style: TextStyle(color: tc, fontSize: 22, fontWeight: FontWeight.bold)),
            ]),
            const Spacer(),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('今日修炼', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12)),
              Text('$_todayCount次', style: const TextStyle(color: Colors.white, fontSize: 16)),
            ]),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Text('今日灵力：${formatEnergy(_system.todaySpiritEnergy)} / ${formatEnergy(info.dailyCap)}',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12)),
            const Spacer(),
            Text(atCap ? '经脉已达极限' : '${(todayPercent * 100).toStringAsFixed(0)}%',
                style: TextStyle(color: atCap ? Colors.red : tc, fontSize: 12)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: todayPercent, minHeight: 6,
              backgroundColor: tc.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(atCap ? Colors.red : tc),
            ),
          ),
          if (atCap) ...[
            const SizedBox(height: 8),
            Text('今日经脉已达极限，请休养生息',
                style: TextStyle(color: Colors.red.withValues(alpha: 0.6), fontSize: 12)),
          ],
        ]),
      ),
    );
  }

  int get _todayCount {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _system.history.where((r) => r.timestamp.isAfter(today)).length;
  }

  // ========== History ==========

  Widget _buildHistorySection(Color tc) {
    final recent = _system.history.take(10).toList();
    if (recent.isEmpty) {
      return Card(
        color: tc.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: tc.withValues(alpha: 0.15)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Icon(Icons.history, color: Colors.white.withValues(alpha: 0.3), size: 40),
            const SizedBox(height: 8),
            Text('暂无修炼记录', style: TextStyle(color: Colors.white.withValues(alpha: 0.4))),
            const SizedBox(height: 4),
            Text('开始运动，踏入修仙之路吧',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.25), fontSize: 12)),
          ]),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Row(children: [
          Icon(Icons.history, color: tc, size: 18),
          const SizedBox(width: 6),
          Text('修炼记录', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 15, fontWeight: FontWeight.w600)),
        ]),
      ),
      ...recent.map((r) => _buildHistoryItem(r, tc)),
    ]);
  }

  Widget _buildHistoryItem(ExerciseRecord record, Color tc) {
    final isNegative = record.actualEnergy < 0;
    return Card(
      color: isNegative ? Colors.red.withValues(alpha: 0.08) : tc.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: isNegative ? Colors.red.withValues(alpha: 0.3) : tc.withValues(alpha: 0.1)),
      ),
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        leading: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: isNegative ? Colors.red.withValues(alpha: 0.2) : tc.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(isNegative ? Icons.dangerous : Icons.fitness_center,
              color: isNegative ? Colors.red : tc, size: 18),
        ),
        title: Text(record.exerciseName,
            style: TextStyle(color: isNegative ? Colors.red : Colors.white, fontWeight: FontWeight.w500)),
        subtitle: Text(record.summary,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11)),
        trailing: Text(
            isNegative ? '${record.actualEnergy} 灵力' : '+${formatEnergy(record.actualEnergy)} 灵力',
            style: TextStyle(color: isNegative ? Colors.red : tc, fontWeight: FontWeight.bold)),
      ),
    );
  }

  // ========== FAB ==========

  Widget _buildExerciseButton(Color tc) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      width: double.infinity, height: 52,
      child: ElevatedButton(
        onPressed: () async {
          final result = await Navigator.push<ExerciseInput>(
            context, MaterialPageRoute(builder: (_) => const ExerciseScreen()),
          );
          if (result != null && mounted) await _handleExercise(result);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: tc, foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 8, shadowColor: tc.withValues(alpha: 0.5),
        ),
        child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.fitness_center, size: 22),
          SizedBox(width: 8),
          Text('开始修炼', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2)),
        ]),
      ),
    );
  }
}
