import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/cultivation.dart' as cult;
import '../models/cultivation_config.dart';
import '../models/cultivation_system.dart';
import '../models/exercise_config.dart';
import '../theme/theme_provider.dart';
import '../utils/local_storage.dart';
import '../widgets/base_card.dart';
import '../widgets/progress_ring.dart';
import '../widgets/bottom_tab_bar.dart';
import 'breakthrough_screen.dart';
import 'admin_screen.dart';

class HomeScreen extends StatefulWidget {
  final ThemeProvider themeProvider;
  const HomeScreen({super.key, required this.themeProvider});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CultivationSystem _system = CultivationSystem();
  bool _loaded = false;
  int _tabIndex = 0;

  // ======== 运动输入状态（功法阁内嵌） ========
  ExerciseDefinition? _selectedEx;
  final _distanceCtrl = TextEditingController();
  final _groupsCtrl = TextEditingController(text: '1');
  final _weightCtrl = TextEditingController(text: '0');
  final _durationCtrl = TextEditingController();
  final _frequencyCtrl = TextEditingController();
  final _paceMinutesCtrl = TextEditingController();
  final _paceSecondsCtrl = TextEditingController();
  FormQuality _formQuality = FormQuality.normal;
  double _previewEnergy = 0;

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
    setState(() {});
    await _saveData();
    if (!mounted) return;

    if (result.heartDemonTriggered) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1A0A0A)
              : const Color(0xFFFFF5F5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Colors.red, width: 1.5),
          ),
          title: const Row(children: [
            Icon(Icons.dangerous, color: Colors.red, size: 28),
            SizedBox(width: 8),
            Text('心魔入侵！', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ]),
          content: Text(result.detail, style: const TextStyle(color: Colors.white70, fontSize: 14)),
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

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('+${result.actualEnergy} 灵力 —— ${input.exercise.name}'),
      backgroundColor: result.cappedByDailyLimit ? Colors.orange.withValues(alpha: 0.9) : Colors.amber.withValues(alpha: 0.9),
      duration: const Duration(seconds: 2),
    ));

    final newInfo = _system.getCurrentRealmInfo();
    if (newInfo.realmIndex > oldInfo.realmIndex) {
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final pwCtrl = TextEditingController();
        String? errorMsg;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF1A0A2E)
                : const Color(0xFFF8FAFC),
            title: const Text('管理员验证', style: TextStyle(color: Colors.deepPurple)),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: pwCtrl, obscureText: true, autofocus: true,
                decoration: InputDecoration(
                  hintText: '请输入管理密码',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.deepPurple)),
                ),
                onSubmitted: (_) {
                  if (pwCtrl.text == '12123') Navigator.pop(ctx, true);
                  else { setDialogState(() => errorMsg = '密码错误，请重试'); pwCtrl.clear(); }
                },
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(errorMsg!, style: const TextStyle(color: Colors.red, fontSize: 13)),
              ],
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
              TextButton(
                  onPressed: () {
                    if (pwCtrl.text == '12123') Navigator.pop(ctx, true);
                    else { setDialogState(() => errorMsg = '密码错误，请重试'); pwCtrl.clear(); }
                  },
                  child: const Text('确认', style: TextStyle(color: Colors.deepPurple))),
            ],
          ),
        );
      },
    );
    if (ok != true || !mounted) return;

    final oldInfo = _system.getCurrentRealmInfo();
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => AdminScreen(system: _system),
    ));
    await _saveData();
    if (!mounted) return;
    setState(() {});

    final newInfo = _system.getCurrentRealmInfo();
    if (newInfo.realmIndex > oldInfo.realmIndex) {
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
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: Theme.of(context).brightness == Brightness.dark
                ? const [Color(0xFF1E293B), Color(0xFF0F172A)]
                : const [Color(0xFFF8FAFC), Color(0xFFE8EEF4)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(tc),
              Expanded(
                child: _tabIndex == 0 ? _buildXiantuTab(info, tc, streak)
                    : _tabIndex == 1 ? _buildGongfaTab(tc)
                    : _tabIndex == 2 ? _buildXiuweiTab(info, tc)
                    : _buildXianfuTab(tc),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomTabBar(
        currentIndex: _tabIndex,
        onTap: (i) {
          HapticFeedback.selectionClick();
          setState(() => _tabIndex = i);
        },
      ),
    );
  }

  // ======== Header ========

  Widget _buildHeader(Color tc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onLongPress: _openAdmin,
            child: Text('运动修仙',
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF333842))),
          ),
          Row(children: [
            // 主题切换按钮
            IconButton(
              icon: Icon(
                isDark ? Icons.wb_sunny_outlined : Icons.nightlight_round,
                color: tc,
                size: 22,
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                widget.themeProvider.toggle();
              },
              tooltip: isDark ? '日常模式' : '修炼模式',
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: tc.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.auto_awesome, color: tc, size: 16),
                const SizedBox(width: 6),
                Text(formatEnergy(_system.totalSpiritEnergy),
                    style: TextStyle(
                        fontFamily: 'Roboto Mono, monospace',
                        fontWeight: FontWeight.bold, color: tc)),
              ]),
            ),
          ]),
        ],
      ),
    );
  }

  // ======== Tab 0: 仙途 ========

  Widget _buildXiantuTab(RealmInfo info, Color tc, StreakInfo streak) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        const SizedBox(height: 8),
        _buildRealmCard(info, tc),
        const SizedBox(height: 12),
        _buildStreakCard(streak, tc),
        const SizedBox(height: 12),
        _buildEnergyCard(info, tc),
        const SizedBox(height: 16),
        _buildHistorySection(tc),
        const SizedBox(height: 24),
      ]),
    );
  }

  Widget _buildRealmCard(RealmInfo info, Color tc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BaseCard(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        Center(
          child: ProgressRing(
            progress: info.progressInRealm,
            size: 100,
            strokeWidth: 8,
            color: tc,
            centerText: '${(info.progressInRealm * 100).toInt()}%',
            subText: info.stageName,
          ),
        ),
        const SizedBox(height: 16),
        Text(info.displayName,
            style: TextStyle(
                fontFamily: 'Source Han Serif SC, serif',
                fontWeight: FontWeight.bold,
                fontSize: 28, color: tc, letterSpacing: 4)),
        const SizedBox(height: 4),
        Text('${info.realmName}境',
            style: TextStyle(
                color: isDark ? Colors.white54 : const Color(0xFF64748B), fontSize: 14)),
        if (!info.isMaxLevel) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: LinearProgressIndicator(
              value: info.progressInRealm, minHeight: 8,
              backgroundColor: tc.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(tc),
            ),
          ),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('距突破到${_nextStageName(info)}还需 ${formatEnergy(info.energyToNextStage)}',
                style: TextStyle(
                    color: isDark ? Colors.white60 : const Color(0xFF64748B), fontSize: 12)),
            Text(info.isMaxLevel ? '' : '突破${info.realmName}→${_nextRealmName(info)}还需 ${formatEnergy(info.energyToNextRealm)}',
                style: TextStyle(color: tc.withValues(alpha: 0.8), fontSize: 12)),
          ]),
        ] else
          Text('已达修仙之巅，大道已成', style: TextStyle(color: tc, fontSize: 16)),
      ]),
    );
  }

  Widget _buildStreakCard(StreakInfo streak, Color tc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (streak.consecutiveDays <= 0) {
      return BaseCard(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          const Icon(Icons.local_fire_department, color: Colors.white24, size: 20),
          const SizedBox(width: 8),
          Text('尚未开始连续修炼',
              style: TextStyle(color: isDark ? Colors.white38 : const Color(0xFF94A3B8), fontSize: 13)),
        ]),
      );
    }
    final nextText = streak.nextMilestone > 0
        ? ' 距${streak.nextMilestone}天还差${streak.nextMilestone - streak.consecutiveDays}天'
        : ' 已达最高加成';

    return BaseCard(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        Icon(Icons.local_fire_department,
            color: streak.bonus > 0 ? Colors.orange : isDark ? Colors.white38 : const Color(0xFF94A3B8), size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Text(streak.title + ' · 连续修炼 ${streak.consecutiveDays} 天 · 永久收益 +${streak.bonusPercent}$nextText',
              style: TextStyle(
                  color: streak.bonus > 0 ? Colors.orange : isDark ? Colors.white60 : const Color(0xFF64748B),
                  fontSize: 12)),
        ),
      ]),
    );
  }

  Widget _buildEnergyCard(RealmInfo info, Color tc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todayPercent = info.dailyCap > 0
        ? (_system.todaySpiritEnergy / info.dailyCap).clamp(0.0, 1.0) : 0.0;
    final atCap = todayPercent >= 1.0;

    return BaseCard(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          Icon(Icons.bolt, color: tc),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('总灵力', style: TextStyle(
                color: isDark ? Colors.white54 : const Color(0xFF64748B), fontSize: 12)),
            Text(formatEnergy(_system.totalSpiritEnergy),
                style: TextStyle(
                    fontFamily: 'Roboto Mono, monospace',
                    fontWeight: FontWeight.bold,
                    fontSize: 22, color: tc)),
          ]),
          const Spacer(),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('今日修炼', style: TextStyle(
                color: isDark ? Colors.white54 : const Color(0xFF64748B), fontSize: 12)),
            Text('$_todayCount次', style: const TextStyle(
                fontFamily: 'Roboto Mono, monospace', fontWeight: FontWeight.bold, fontSize: 16)),
          ]),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Text('今日灵力：${formatEnergy(_system.todaySpiritEnergy)} / ${formatEnergy(info.dailyCap)}',
              style: TextStyle(color: isDark ? Colors.white54 : const Color(0xFF64748B), fontSize: 12)),
          const Spacer(),
          Text(atCap ? '经脉已达极限' : '${(todayPercent * 100).toInt()}%',
              style: TextStyle(
                  color: atCap ? Colors.red : tc,
                  fontFamily: 'Roboto Mono, monospace',
                  fontWeight: FontWeight.bold, fontSize: 12)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: LinearProgressIndicator(
            value: todayPercent, minHeight: 6,
            backgroundColor: tc.withValues(alpha: 0.12),
            valueColor: AlwaysStoppedAnimation(atCap ? Colors.red : tc),
          ),
        ),
        if (atCap) ...[
          const SizedBox(height: 8),
          Text('今日经脉已达极限，请休养生息',
              style: TextStyle(color: Colors.red.withValues(alpha: 0.7), fontSize: 12)),
        ],
      ]),
    );
  }

  int get _todayCount {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _system.history.where((r) => r.timestamp.isAfter(today)).length;
  }

  Widget _buildHistorySection(Color tc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final recent = _system.history.take(10).toList();
    if (recent.isEmpty) {
      return BaseCard(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Icon(Icons.history, color: isDark ? Colors.white24 : const Color(0xFFCBD5E1), size: 40),
          const SizedBox(height: 8),
          Text('暂无修炼记录', style: TextStyle(color: isDark ? Colors.white38 : const Color(0xFF94A3B8))),
          const SizedBox(height: 4),
          Text('开始运动，踏入修仙之路吧',
              style: TextStyle(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1), fontSize: 12)),
        ]),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Row(children: [
          Icon(Icons.history, color: tc, size: 18),
          const SizedBox(width: 6),
          Text('修炼记录', style: TextStyle(
              color: isDark ? Colors.white70 : const Color(0xFF64748B), fontSize: 15, fontWeight: FontWeight.w600)),
        ]),
      ),
      ...recent.map((r) {
        final neg = r.actualEnergy < 0;
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: BaseCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: neg ? Colors.red.withValues(alpha: 0.15) : tc.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(neg ? Icons.dangerous : Icons.fitness_center,
                    color: neg ? Colors.red : tc, size: 18),
              ),
              title: Text(r.exerciseName,
                  style: TextStyle(color: neg ? Colors.red : (isDark ? Colors.white : const Color(0xFF333842)), fontWeight: FontWeight.w500)),
              subtitle: Text(r.summary,
                  style: TextStyle(color: isDark ? Colors.white38 : const Color(0xFF94A3B8), fontSize: 11)),
              trailing: Text(
                  neg ? '${r.actualEnergy} 灵力' : '+${formatEnergy(r.actualEnergy)} 灵力',
                  style: TextStyle(
                      fontFamily: 'Roboto Mono, monospace', fontWeight: FontWeight.bold,
                      color: neg ? Colors.red : tc)),
            ),
          ),
        );
      }),
    ]);
  }

  // ======== Tab 1: 功法阁（运动修炼） ========

  void _selectEx(ExerciseDefinition ex) {
    setState(() {
      _selectedEx = ex;
      _previewEnergy = 0;
      _distanceCtrl.clear();
      _groupsCtrl.text = '1';
      _weightCtrl.text = '0';
      _durationCtrl.clear();
      _frequencyCtrl.clear();
      _paceMinutesCtrl.clear();
      _paceSecondsCtrl.clear();
      _formQuality = FormQuality.normal;
    });
  }

  double _readPace() {
    final h = 0;
    final m = int.tryParse(_paceMinutesCtrl.text) ?? 0;
    final s = int.tryParse(_paceSecondsCtrl.text) ?? 0;
    if (m == 0 && s == 0) return 0;
    return TimeUtil.toDecimalMinutes(h, m, s);
  }

  void _recalc() {
    if (_selectedEx == null) return;
    final input = _buildExInput();
    setState(() => _previewEnergy = ExerciseCalculator.calculateBaseEnergy(input));
  }

  ExerciseInput _buildExInput() {
    final ex = _selectedEx!;
    final dist = double.tryParse(_distanceCtrl.text) ?? 0;
    final groups = int.tryParse(_groupsCtrl.text) ?? 1;
    final weight = double.tryParse(_weightCtrl.text) ?? 0;
    final dur = double.tryParse(_durationCtrl.text) ?? 0;
    final freq = double.tryParse(_frequencyCtrl.text) ?? 0;
    return ExerciseInput(
      exercise: ex, distance: dist, actualPace: _readPace(),
      actualFrequency: freq, groups: groups.clamp(1, 100),
      extraWeight: weight.clamp(0, 500), formQuality: _formQuality,
      durationMinutes: dur,
    );
  }

  void _confirmEx() {
    if (_selectedEx == null || _previewEnergy <= 0) return;
    _handleExercise(_buildExInput());
  }

  Widget _buildGongfaTab(Color tc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.secondary;
    final exercises = ExerciseDefinition.all;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // 运动分类选择
        ...['有氧竞速', '高频爆发', '力量抗阻', '静力耐力'].map((title) {
          final cat = title == '有氧竞速' ? ExerciseCategory.cardio
              : title == '高频爆发' ? ExerciseCategory.burst
              : title == '力量抗阻' ? ExerciseCategory.strength
              : ExerciseCategory.endurance;
          final items = exercises.where((e) => e.category == cat).toList();
          if (items.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(title,
                    style: TextStyle(color: isDark ? Colors.white54 : const Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              Wrap(spacing: 8, runSpacing: 8,
                children: items.map((e) {
                  final sel = _selectedEx?.name == e.name;
                  return GestureDetector(
                    onTap: () => _selectEx(e),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      decoration: BoxDecoration(
                        color: sel ? accent.withValues(alpha: 0.2) : (isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFE8EEF4)),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: sel ? accent.withValues(alpha: 0.6) : (isDark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE2E8F0))),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(e.icon, size: 14, color: sel ? accent : (isDark ? Colors.white60 : const Color(0xFF64748B))),
                        const SizedBox(width: 3),
                        Text(e.name, style: TextStyle(color: sel ? accent : (isDark ? Colors.white70 : const Color(0xFF64748B)), fontSize: 12)),
                      ]),
                    ),
                  );
                }).toList(),
              ),
            ]),
          );
        }),

        // 输入区
        if (_selectedEx != null) ...[
          const SizedBox(height: 8),
          _buildExInputCard(accent, isDark),
        ],
        const SizedBox(height: 24),
      ]),
    );
  }

  Widget _buildExInputCard(Color accent, bool isDark) {
    final ex = _selectedEx!;
    return Card(
      color: isDark ? accent.withValues(alpha: 0.08) : const Color(0xFFFFFFFF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? accent.withValues(alpha: 0.2) : const Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(ex.icon, color: accent, size: 22),
            const SizedBox(width: 8),
            Expanded(child: Text('${ex.name} · ${ex.description}',
                style: TextStyle(color: accent.withValues(alpha: 0.8), fontSize: 13))),
          ]),
          const SizedBox(height: 16),
          ..._exFields(ex, isDark),
          if (ex.category == ExerciseCategory.strength || ex.category == ExerciseCategory.endurance) ...[
            const SizedBox(height: 12),
            _formSelector(accent, isDark),
          ],
          if (_previewEnergy > 0) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity, padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: accent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.bolt, color: accent, size: 20),
                const SizedBox(width: 6),
                Text('基础灵力：${_previewEnergy.toStringAsFixed(1)}',
                    style: TextStyle(color: accent, fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Roboto Mono, monospace')),
              ]),
            ),
            const SizedBox(height: 6),
            Center(child: Text('（不含道心加成与边际递减）',
                style: TextStyle(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1), fontSize: 11))),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity, height: 48,
              child: ElevatedButton(
                onPressed: _confirmEx,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent, foregroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('完成修炼', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 2)),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  List<Widget> _exFields(ExerciseDefinition ex, bool isDark) {
    switch (ex.category) {
      case ExerciseCategory.cardio:
        final isSwim = ex.name == '游泳';
        return [
          _tfield('距离（${ex.unitLabel}）', _distanceCtrl, hint: isSwim ? '如 10（即1000米）' : '如 5（即5公里，不是5000米）', isDark: isDark, onChanged: _recalc),
          const SizedBox(height: 14),
          _paceField(ex, isDark),
        ];
      case ExerciseCategory.burst:
        return [
          _tfield('实际频次（次/分钟）', _frequencyCtrl, hint: '标准${ex.standardFrequency?.toStringAsFixed(0) ?? "—"}次/分钟', isDark: isDark, onChanged: _recalc),
        ];
      case ExerciseCategory.strength:
        return [
          _tfield('组数（每组10次）', _groupsCtrl, hint: '如 3（1~50组）', isDark: isDark, onChanged: _recalc, isInt: true),
          const SizedBox(height: 12),
          _tfield('额外负重（公斤）', _weightCtrl, hint: '0=自重', isDark: isDark, onChanged: _recalc),
        ];
      case ExerciseCategory.endurance:
        return [
          _tfield('持续时间（分钟）', _durationCtrl, hint: '如 2', isDark: isDark, onChanged: _recalc),
        ];
    }
  }

  Widget _paceField(ExerciseDefinition ex, bool isDark) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('实际配速（分钟:秒/${ex.unitLabel}）', style: TextStyle(color: isDark ? Colors.white54 : const Color(0xFF64748B), fontSize: 12)),
      const SizedBox(height: 6),
      Row(children: [
        SizedBox(width: 50,
          child: _miniField(_paceMinutesCtrl, '分', isDark, _recalc)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(':', style: TextStyle(color: isDark ? Colors.white54 : const Color(0xFF64748B), fontSize: 18)),
        ),
        SizedBox(width: 50,
          child: _miniField(_paceSecondsCtrl, '秒', isDark, _recalc)),
        const SizedBox(width: 12),
        Expanded(child: Text('标准 ${_fmtPace(ex.standardPace!)}/${ex.unitLabel}，留空默认',
            style: TextStyle(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1), fontSize: 11))),
      ]),
    ]);
  }

  String _fmtPace(double d) {
    final p = TimeUtil.fromDecimalMinutes(d);
    if (p[1] > 0 && p[2] > 0) return '${p[1]}分${p[2]}秒';
    if (p[1] > 0) return '${p[1]}分';
    return '${p[2]}秒';
  }

  Widget _miniField(TextEditingController ctrl, String hint, bool isDark, VoidCallback onChanged) {
    return TextField(
      controller: ctrl, keyboardType: TextInputType.number, textAlign: TextAlign.center,
      style: TextStyle(color: isDark ? Colors.white : const Color(0xFF333842), fontSize: 16),
      decoration: InputDecoration(
        hintText: hint, hintStyle: TextStyle(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1), fontSize: 13),
        filled: true, fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFE2E8F0))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Theme.of(context).colorScheme.secondary)),
      ),
      onChanged: (_) => onChanged(),
    );
  }

  Widget _tfield(String label, TextEditingController ctrl, {String? hint, bool isDark = true, VoidCallback? onChanged, bool isInt = false}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: isDark ? Colors.white54 : const Color(0xFF64748B), fontSize: 12)),
      const SizedBox(height: 6),
      TextField(
        controller: ctrl,
        keyboardType: isInt ? TextInputType.number : const TextInputType.numberWithOptions(decimal: true),
        style: TextStyle(color: isDark ? Colors.white : const Color(0xFF333842), fontSize: 16),
        decoration: InputDecoration(
          hintText: hint, hintStyle: TextStyle(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1), fontSize: 13),
          filled: true, fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFE2E8F0))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFE2E8F0))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Theme.of(context).colorScheme.secondary)),
        ),
        onChanged: (_) => onChanged?.call(),
      ),
    ]);
  }

  Widget _formSelector(Color accent, bool isDark) {
    return Row(children: [
      Text('动作标准度：', style: TextStyle(color: isDark ? Colors.white54 : const Color(0xFF64748B), fontSize: 12)),
      const SizedBox(width: 8),
      ...FormQuality.values.map((q) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(q.label, style: const TextStyle(fontSize: 12)),
          selected: _formQuality == q,
          onSelected: (sel) { if (sel) { setState(() => _formQuality = q); _recalc(); } },
          selectedColor: accent.withValues(alpha: 0.3),
          backgroundColor: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
          checkmarkColor: accent,
          labelStyle: TextStyle(color: _formQuality == q ? accent : (isDark ? Colors.white60 : const Color(0xFF64748B))),
          side: BorderSide(color: _formQuality == q ? accent : (isDark ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFE2E8F0))),
        ),
      )),
    ]);
  }

  // ======== Tab 2: 修为 (placeholder) ========

  Widget _buildXiuweiTab(RealmInfo info, Color tc) {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.bolt, size: 64, color: tc.withValues(alpha: 0.4)),
        const SizedBox(height: 16),
        Text('修为详情', style: TextStyle(
            fontFamily: 'Source Han Serif SC, serif',
            fontWeight: FontWeight.bold, fontSize: 24, color: tc)),
        const SizedBox(height: 16),
        Text('${info.realmName}境 · ${info.stageName}',
            style: TextStyle(color: tc, fontSize: 16)),
        Text('总灵力：${formatEnergy(_system.totalSpiritEnergy)}',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
      ]),
    );
  }

  // ======== Tab 3: 仙府 (placeholder) ========

  Widget _buildXianfuTab(Color tc) {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.account_balance, size: 64, color: tc.withValues(alpha: 0.4)),
        const SizedBox(height: 16),
        Text('仙府', style: TextStyle(
            fontFamily: 'Source Han Serif SC, serif',
            fontWeight: FontWeight.bold, fontSize: 24, color: tc)),
        const SizedBox(height: 8),
        Text('即将开放，敬请期待',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5))),
      ]),
    );
  }
}
