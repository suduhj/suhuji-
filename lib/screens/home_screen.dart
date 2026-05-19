import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/cultivation.dart' as cult;
import '../models/cultivation_config.dart';
import '../models/cultivation_system.dart';
import '../models/exercise_config.dart';
import '../theme/theme_provider.dart';
import '../utils/local_storage.dart';
import '../utils/exercise_stats.dart';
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

  @override
  void dispose() {
    _distanceCtrl.dispose();
    _groupsCtrl.dispose();
    _weightCtrl.dispose();
    _durationCtrl.dispose();
    _frequencyCtrl.dispose();
    _paceMinutesCtrl.dispose();
    _paceSecondsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final storage = LocalStorage();
    final themeMode = storage.getStringSync('theme_mode');
    // 延迟到首帧后设置主题，避免在 build 阶段触发 notifyListeners
    if (themeMode == 'light') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.themeProvider.setLight();
      });
    } else if (themeMode == 'dark') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.themeProvider.setDark();
      });
    }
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

  Future<void> _saveThemePreference(ThemeMode mode) async {
    final storage = LocalStorage();
    await storage.setString(
      'theme_mode',
      mode == ThemeMode.light ? 'light' : 'dark',
    );
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    if (mode == ThemeMode.light) {
      widget.themeProvider.setLight();
    } else {
      widget.themeProvider.setDark();
    }
    await _saveThemePreference(mode);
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
          title: const Row(
            children: [
              Icon(Icons.dangerous, color: Colors.red, size: 28),
              SizedBox(width: 8),
              Text(
                '心魔入侵！',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Text(
            result.detail,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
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
    if (newInfo.realmIndex > oldInfo.realmIndex) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BreakthroughScreen(
            oldRealmIndex: oldInfo.realmIndex,
            newInfo: newInfo,
            totalSpiritEnergy: _system.totalSpiritEnergy,
          ),
        ),
      );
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
            title: const Text(
              '管理员验证',
              style: TextStyle(color: Colors.deepPurple),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: pwCtrl,
                  obscureText: true,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: '请输入管理密码',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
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
                  Text(
                    errorMsg!,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('取消'),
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
                child: const Text(
                  '确认',
                  style: TextStyle(color: Colors.deepPurple),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (ok != true || !mounted) return;

    final oldInfo = _system.getCurrentRealmInfo();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AdminScreen(system: _system)),
    );
    await _saveData();
    if (!mounted) return;
    setState(() {});

    final newInfo = _system.getCurrentRealmInfo();
    if (newInfo.realmIndex > oldInfo.realmIndex) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BreakthroughScreen(
            oldRealmIndex: oldInfo.realmIndex,
            newInfo: newInfo,
            totalSpiritEnergy: _system.totalSpiritEnergy,
          ),
        ),
      );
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
                child: _tabIndex == 0
                    ? _buildXiantuTab(info, tc, streak)
                    : _tabIndex == 1
                    ? _buildGongfaTab(tc)
                    : _tabIndex == 2
                    ? _buildXiuweiTab(info, tc)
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
            child: Text(
              '运动修仙',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF333842),
              ),
            ),
          ),
          Row(
            children: [
              // 主题切换按钮
              IconButton(
                icon: Icon(
                  isDark ? Icons.wb_sunny_outlined : Icons.nightlight_round,
                  color: tc,
                  size: 22,
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  _setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
                },
                tooltip: isDark ? '日常模式' : '修炼模式',
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tc.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome, color: tc, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      formatEnergy(_system.totalSpiritEnergy),
                      style: TextStyle(
                        fontFamily: 'Roboto Mono, monospace',
                        fontWeight: FontWeight.bold,
                        color: tc,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ======== Tab 0: 仙途 ========

  Widget _buildXiantuTab(RealmInfo info, Color tc, StreakInfo streak) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 8),
          _buildRealmCard(info, tc),
          const SizedBox(height: 12),
          _buildStreakCard(streak, tc),
          const SizedBox(height: 12),
          _buildEnergyCard(info, tc),
          const SizedBox(height: 16),
          _buildHistorySection(tc),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildRealmCard(RealmInfo info, Color tc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BaseCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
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
          Text(
            info.displayName,
            style: TextStyle(
              fontFamily: 'Source Han Serif SC, serif',
              fontWeight: FontWeight.bold,
              fontSize: 28,
              color: tc,
              letterSpacing: 4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${info.realmName}境',
            style: TextStyle(
              color: isDark ? Colors.white54 : const Color(0xFF64748B),
              fontSize: 14,
            ),
          ),
          if (!info.isMaxLevel) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: LinearProgressIndicator(
                value: info.progressInRealm,
                minHeight: 8,
                backgroundColor: tc.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation(tc),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '距突破到${_nextStageName(info)}还需 ${formatEnergy(info.energyToNextStage)}',
                  style: TextStyle(
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
                Text(
                  info.isMaxLevel
                      ? ''
                      : '突破${info.realmName}→${_nextRealmName(info)}还需 ${formatEnergy(info.energyToNextRealm)}',
                  style: TextStyle(
                    color: tc.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ] else
            Text('已达修仙之巅，大道已成', style: TextStyle(color: tc, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildStreakCard(StreakInfo streak, Color tc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (streak.consecutiveDays <= 0) {
      return BaseCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(
              Icons.local_fire_department,
              color: Colors.white24,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              '尚未开始连续修炼',
              style: TextStyle(
                color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }
    final nextText = streak.nextMilestone > 0
        ? ' 距${streak.nextMilestone}天还差${streak.nextMilestone - streak.consecutiveDays}天'
        : ' 已达最高加成';

    return BaseCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(
            Icons.local_fire_department,
            color: streak.bonus > 0
                ? Colors.orange
                : isDark
                ? Colors.white38
                : const Color(0xFF94A3B8),
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${streak.title} · 连续修炼 ${streak.consecutiveDays} 天 · 永久收益 +${streak.bonusPercent}$nextText',
              style: TextStyle(
                color: streak.bonus > 0
                    ? Colors.orange
                    : isDark
                    ? Colors.white60
                    : const Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnergyCard(RealmInfo info, Color tc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todayPercent = info.dailyCap > 0
        ? (_system.todaySpiritEnergy / info.dailyCap).clamp(0.0, 1.0)
        : 0.0;
    final atCap = todayPercent >= 1.0;

    return BaseCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.bolt, color: tc),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '总灵力',
                    style: TextStyle(
                      color: isDark ? Colors.white54 : const Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    formatEnergy(_system.totalSpiritEnergy),
                    style: TextStyle(
                      fontFamily: 'Roboto Mono, monospace',
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                      color: tc,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '今日修炼',
                    style: TextStyle(
                      color: isDark ? Colors.white54 : const Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '$_todayCount次',
                    style: const TextStyle(
                      fontFamily: 'Roboto Mono, monospace',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '今日灵力：${formatEnergy(_system.todaySpiritEnergy)} / ${formatEnergy(info.dailyCap)}',
                style: TextStyle(
                  color: isDark ? Colors.white54 : const Color(0xFF64748B),
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                atCap ? '经脉已达极限' : '${(todayPercent * 100).toInt()}%',
                style: TextStyle(
                  color: atCap ? Colors.red : tc,
                  fontFamily: 'Roboto Mono, monospace',
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: LinearProgressIndicator(
              value: todayPercent,
              minHeight: 6,
              backgroundColor: tc.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(atCap ? Colors.red : tc),
            ),
          ),
          if (atCap) ...[
            const SizedBox(height: 8),
            Text(
              '今日经脉已达极限，请休养生息',
              style: TextStyle(
                color: Colors.red.withValues(alpha: 0.7),
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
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
        child: Column(
          children: [
            Icon(
              Icons.history,
              color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
              size: 40,
            ),
            const SizedBox(height: 8),
            Text(
              '暂无修炼记录',
              style: TextStyle(
                color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '开始运动，踏入修仙之路吧',
              style: TextStyle(
                color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Row(
            children: [
              Icon(Icons.history, color: tc, size: 18),
              const SizedBox(width: 6),
              Text(
                '修炼记录',
                style: TextStyle(
                  color: isDark ? Colors.white70 : const Color(0xFF64748B),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        ...recent.map((r) {
          final neg = r.actualEnergy < 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: BaseCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: neg
                        ? Colors.red.withValues(alpha: 0.15)
                        : tc.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    neg ? Icons.dangerous : Icons.fitness_center,
                    color: neg ? Colors.red : tc,
                    size: 18,
                  ),
                ),
                title: Text(
                  r.exerciseName,
                  style: TextStyle(
                    color: neg
                        ? Colors.red
                        : (isDark ? Colors.white : const Color(0xFF333842)),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  r.summary,
                  style: TextStyle(
                    color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                    fontSize: 11,
                  ),
                ),
                trailing: Text(
                  neg
                      ? '${r.actualEnergy} 灵力'
                      : '+${formatEnergy(r.actualEnergy)} 灵力',
                  style: TextStyle(
                    fontFamily: 'Roboto Mono, monospace',
                    fontWeight: FontWeight.bold,
                    color: neg ? Colors.red : tc,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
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
    setState(
      () => _previewEnergy = ExerciseCalculator.calculateBaseEnergy(input),
    );
  }

  ExerciseInput _buildExInput() {
    final ex = _selectedEx!;
    final dist = double.tryParse(_distanceCtrl.text) ?? 0;
    final groups = int.tryParse(_groupsCtrl.text) ?? 1;
    final weight = double.tryParse(_weightCtrl.text) ?? 0;
    final dur = double.tryParse(_durationCtrl.text) ?? 0;
    final freq = double.tryParse(_frequencyCtrl.text) ?? 0;
    return ExerciseInput(
      exercise: ex,
      distance: dist,
      actualPace: _readPace(),
      actualFrequency: freq,
      groups: groups.clamp(1, 100),
      extraWeight: weight.clamp(0, 500),
      formQuality: _formQuality,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 运动分类选择
          ...['有氧竞速', '高频爆发', '力量抗阻', '静力耐力'].map((title) {
            final cat = title == '有氧竞速'
                ? ExerciseCategory.cardio
                : title == '高频爆发'
                ? ExerciseCategory.burst
                : title == '力量抗阻'
                ? ExerciseCategory.strength
                : ExerciseCategory.endurance;
            final items = exercises.where((e) => e.category == cat).toList();
            if (items.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      title,
                      style: TextStyle(
                        color: isDark
                            ? Colors.white54
                            : const Color(0xFF64748B),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: items.map((e) {
                      final sel = _selectedEx?.name == e.name;
                      return GestureDetector(
                        onTap: () => _selectEx(e),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: sel
                                ? accent.withValues(alpha: 0.2)
                                : (isDark
                                      ? Colors.white.withValues(alpha: 0.05)
                                      : const Color(0xFFE8EEF4)),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: sel
                                  ? accent.withValues(alpha: 0.6)
                                  : (isDark
                                        ? Colors.white.withValues(alpha: 0.1)
                                        : const Color(0xFFE2E8F0)),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                e.icon,
                                size: 14,
                                color: sel
                                    ? accent
                                    : (isDark
                                          ? Colors.white60
                                          : const Color(0xFF64748B)),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                e.name,
                                style: TextStyle(
                                  color: sel
                                      ? accent
                                      : (isDark
                                            ? Colors.white70
                                            : const Color(0xFF64748B)),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          }),

          // 输入区
          if (_selectedEx != null) ...[
            const SizedBox(height: 8),
            _buildExInputCard(accent, isDark),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildExInputCard(Color accent, bool isDark) {
    final ex = _selectedEx!;
    return Card(
      color: isDark ? accent.withValues(alpha: 0.08) : const Color(0xFFFFFFFF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark
              ? accent.withValues(alpha: 0.2)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(ex.icon, color: accent, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${ex.name} · ${ex.description}',
                    style: TextStyle(
                      color: accent.withValues(alpha: 0.8),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ..._exFields(ex, isDark),
            if (ex.category == ExerciseCategory.strength ||
                ex.category == ExerciseCategory.endurance) ...[
              const SizedBox(height: 12),
              _formSelector(accent, isDark),
            ],
            if (_previewEnergy > 0) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.bolt, color: accent, size: 20),
                    const SizedBox(width: 6),
                    Text(
                      '基础灵力：${_previewEnergy.toStringAsFixed(1)}',
                      style: TextStyle(
                        color: accent,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto Mono, monospace',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  '（不含道心加成与边际递减）',
                  style: TextStyle(
                    color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _confirmEx,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: isDark
                        ? const Color(0xFF1E293B)
                        : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    '完成修炼',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _exFields(ExerciseDefinition ex, bool isDark) {
    switch (ex.category) {
      case ExerciseCategory.cardio:
        final isSwim = ex.name == '游泳';
        return [
          _tfield(
            '距离（${ex.unitLabel}）',
            _distanceCtrl,
            hint: isSwim ? '如 10（即1000米）' : '如 5（即5公里，不是5000米）',
            isDark: isDark,
            onChanged: _recalc,
          ),
          const SizedBox(height: 14),
          _paceField(ex, isDark),
        ];
      case ExerciseCategory.burst:
        return [
          _tfield(
            '实际频次（次/分钟）',
            _frequencyCtrl,
            hint: '标准${ex.standardFrequency?.toStringAsFixed(0) ?? "—"}次/分钟',
            isDark: isDark,
            onChanged: _recalc,
          ),
        ];
      case ExerciseCategory.strength:
        return [
          _tfield(
            '组数（每组10次）',
            _groupsCtrl,
            hint: '如 3（1~50组）',
            isDark: isDark,
            onChanged: _recalc,
            isInt: true,
          ),
          const SizedBox(height: 12),
          _tfield(
            '额外负重（公斤）',
            _weightCtrl,
            hint: '0=自重',
            isDark: isDark,
            onChanged: _recalc,
          ),
        ];
      case ExerciseCategory.endurance:
        return [
          _tfield(
            '持续时间（分钟）',
            _durationCtrl,
            hint: '如 2',
            isDark: isDark,
            onChanged: _recalc,
          ),
        ];
    }
  }

  Widget _paceField(ExerciseDefinition ex, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '实际配速（分钟:秒/${ex.unitLabel}）',
          style: TextStyle(
            color: isDark ? Colors.white54 : const Color(0xFF64748B),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            SizedBox(
              width: 50,
              child: _miniField(_paceMinutesCtrl, '分', isDark, _recalc),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                ':',
                style: TextStyle(
                  color: isDark ? Colors.white54 : const Color(0xFF64748B),
                  fontSize: 18,
                ),
              ),
            ),
            SizedBox(
              width: 50,
              child: _miniField(_paceSecondsCtrl, '秒', isDark, _recalc),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '标准 ${_fmtPace(ex.standardPace!)}/${ex.unitLabel}，留空默认',
                style: TextStyle(
                  color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _fmtPace(double d) {
    final p = TimeUtil.fromDecimalMinutes(d);
    if (p[1] > 0 && p[2] > 0) return '${p[1]}分${p[2]}秒';
    if (p[1] > 0) return '${p[1]}分';
    return '${p[2]}秒';
  }

  Widget _miniField(
    TextEditingController ctrl,
    String hint,
    bool isDark,
    VoidCallback onChanged,
  ) {
    return TextField(
      controller: ctrl,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: isDark ? Colors.white : const Color(0xFF333842),
        fontSize: 16,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
          fontSize: 13,
        ),
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : const Color(0xFFF1F5F9),
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.15)
                : const Color(0xFFE2E8F0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.secondary,
          ),
        ),
      ),
      onChanged: (_) => onChanged(),
    );
  }

  Widget _tfield(
    String label,
    TextEditingController ctrl, {
    String? hint,
    bool isDark = true,
    VoidCallback? onChanged,
    bool isInt = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDark ? Colors.white54 : const Color(0xFF64748B),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: isInt
              ? TextInputType.number
              : const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF333842),
            fontSize: 16,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
              fontSize: 13,
            ),
            filled: true,
            fillColor: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : const Color(0xFFF1F5F9),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.15)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.15)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
          ),
          onChanged: (_) => onChanged?.call(),
        ),
      ],
    );
  }

  Widget _formSelector(Color accent, bool isDark) {
    return Row(
      children: [
        Text(
          '动作标准度：',
          style: TextStyle(
            color: isDark ? Colors.white54 : const Color(0xFF64748B),
            fontSize: 12,
          ),
        ),
        const SizedBox(width: 8),
        ...FormQuality.values.map(
          (q) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(q.label, style: const TextStyle(fontSize: 12)),
              selected: _formQuality == q,
              onSelected: (sel) {
                if (sel) {
                  setState(() => _formQuality = q);
                  _recalc();
                }
              },
              selectedColor: accent.withValues(alpha: 0.3),
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0xFFF1F5F9),
              checkmarkColor: accent,
              labelStyle: TextStyle(
                color: _formQuality == q
                    ? accent
                    : (isDark ? Colors.white60 : const Color(0xFF64748B)),
              ),
              side: BorderSide(
                color: _formQuality == q
                    ? accent
                    : (isDark
                          ? Colors.white.withValues(alpha: 0.15)
                          : const Color(0xFFE2E8F0)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ======== Tab 2: 修为 ========

  Widget _buildXiuweiTab(RealmInfo info, Color tc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stageProgress = _currentStageProgress(info);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BaseCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ProgressRing(
                      progress: info.progressInRealm,
                      size: 88,
                      strokeWidth: 7,
                      color: tc,
                      centerText: '${(info.progressInRealm * 100).toInt()}%',
                      subText: '本境',
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '修为详情',
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white54
                                  : const Color(0xFF64748B),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            info.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Source Han Serif SC, serif',
                              fontWeight: FontWeight.bold,
                              fontSize: 28,
                              color: tc,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '总灵力 ${formatEnergy(_system.totalSpiritEnergy)} · 今日上限 ${formatEnergy(info.dailyCap)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildXiuweiStatGrid(info, tc, isDark),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildStageProgressCard(info, tc, isDark, stageProgress),
          const SizedBox(height: 12),
          _buildRealmTableCard(info, isDark),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  double _currentStageProgress(RealmInfo info) {
    final stageTotal = info.stageEndInRealm - info.stageStartInRealm;
    if (stageTotal <= 0) return info.isMaxLevel ? 1.0 : 0.0;
    final currentInStage =
        _system.totalSpiritEnergy -
        info.realmStartEnergy -
        info.stageStartInRealm;
    return (currentInStage / stageTotal).clamp(0.0, 1.0);
  }

  Widget _buildXiuweiStatGrid(RealmInfo info, Color tc, bool isDark) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _xiuweiStatTile(
                '本境配额',
                formatEnergy(info.realmQuota),
                Icons.account_tree_outlined,
                tc,
                isDark,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _xiuweiStatTile(
                '本境已修',
                formatEnergy(_system.totalSpiritEnergy - info.realmStartEnergy),
                Icons.trending_up,
                tc,
                isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _xiuweiStatTile(
                '距下一阶段',
                info.isMaxLevel ? '圆满' : formatEnergy(info.energyToNextStage),
                Icons.stairs_outlined,
                tc,
                isDark,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _xiuweiStatTile(
                '距下一境界',
                info.isMaxLevel ? '大道已成' : formatEnergy(info.energyToNextRealm),
                Icons.auto_awesome,
                tc,
                isDark,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _xiuweiStatTile(
    String label,
    String value,
    IconData icon,
    Color tc,
    bool isDark,
  ) {
    return Container(
      constraints: const BoxConstraints(minHeight: 78),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tc.withValues(alpha: isDark ? 0.10 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tc.withValues(alpha: isDark ? 0.16 : 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: tc),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white54 : const Color(0xFF64748B),
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: tc,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto Mono, monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStageProgressCard(
    RealmInfo info,
    Color tc,
    bool isDark,
    double stageProgress,
  ) {
    final stageStart = info.realmStartEnergy + info.stageStartInRealm;
    final stageEnd = info.realmStartEnergy + info.stageEndInRealm;

    return BaseCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timeline, color: tc, size: 18),
              const SizedBox(width: 6),
              Text(
                '阶段进度',
                style: TextStyle(
                  color: isDark ? Colors.white70 : const Color(0xFF333842),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '${(stageProgress * 100).toInt()}%',
                style: TextStyle(
                  color: tc,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto Mono, monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: LinearProgressIndicator(
              value: stageProgress,
              minHeight: 8,
              backgroundColor: tc.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(tc),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${info.stageName}范围：${formatEnergy(stageStart)} - ${formatEnergy(stageEnd)} 灵力',
            style: TextStyle(
              color: isDark ? Colors.white54 : const Color(0xFF64748B),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(CultivationConfig.stageNames.length, (index) {
            final start = _stageStartFor(
              info.realmStartEnergy,
              info.realmQuota,
              index,
            );
            final end = _stageEndFor(
              info.realmStartEnergy,
              info.realmQuota,
              index,
            );
            final active = info.stageIndex == index;
            final passed = info.stageIndex > index || info.isMaxLevel;
            return _stageRow(
              name: CultivationConfig.stageNames[index],
              range: '${formatEnergy(start)} - ${formatEnergy(end)}',
              status: active
                  ? '当前'
                  : passed
                  ? '已达'
                  : '未达',
              active: active,
              passed: passed,
              tc: tc,
              isDark: isDark,
            );
          }),
        ],
      ),
    );
  }

  int _stageStartFor(int realmStart, int realmQuota, int stageIndex) {
    final thresholds = [
      0.0,
      CultivationConfig.qianThreshold,
      CultivationConfig.zhongThreshold,
      CultivationConfig.houThreshold,
    ];
    return realmStart + (realmQuota * thresholds[stageIndex]).toInt();
  }

  int _stageEndFor(int realmStart, int realmQuota, int stageIndex) {
    final thresholds = [
      CultivationConfig.qianThreshold,
      CultivationConfig.zhongThreshold,
      CultivationConfig.houThreshold,
      CultivationConfig.yuanManThreshold,
    ];
    return realmStart + (realmQuota * thresholds[stageIndex]).toInt();
  }

  Widget _stageRow({
    required String name,
    required String range,
    required String status,
    required bool active,
    required bool passed,
    required Color tc,
    required bool isDark,
  }) {
    final rowColor = active
        ? tc
        : passed
        ? (isDark ? Colors.white54 : const Color(0xFF64748B))
        : (isDark ? Colors.white30 : const Color(0xFFCBD5E1));
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: active || passed ? rowColor : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(color: rowColor),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 44,
            child: Text(
              name,
              style: TextStyle(
                color: rowColor,
                fontSize: 12,
                fontWeight: active ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Expanded(
            child: Text(
              range,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark ? Colors.white54 : const Color(0xFF64748B),
                fontSize: 12,
                fontFamily: 'Roboto Mono, monospace',
              ),
            ),
          ),
          Text(
            status,
            style: TextStyle(
              color: rowColor,
              fontSize: 12,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRealmTableCard(RealmInfo info, bool isDark) {
    return BaseCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.view_list_outlined,
                color: _themeColor(info),
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                '境界速查',
                style: TextStyle(
                  color: isDark ? Colors.white70 : const Color(0xFF333842),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...List.generate(CultivationConfig.realmNames.length, (index) {
            final realmColor = Color(cult.realmColor(index));
            final start = CultivationConfig.cumulativeForRealmStart(index);
            final quota = CultivationConfig.realmQuota(index);
            final dailyCap = CultivationConfig.dailySpiritCap(index);
            final current = info.realmIndex == index;
            return _realmRow(
              name: CultivationConfig.realmNames[index],
              start: start,
              quota: quota,
              dailyCap: dailyCap,
              color: realmColor,
              current: current,
              isDark: isDark,
            );
          }),
        ],
      ),
    );
  }

  Widget _realmRow({
    required String name,
    required int start,
    required int quota,
    required int dailyCap,
    required Color color,
    required bool current,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: current
            ? color.withValues(alpha: isDark ? 0.16 : 0.10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: current
              ? color.withValues(alpha: 0.45)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : const Color(0xFFE2E8F0)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 42,
            child: Text(
              name,
              style: TextStyle(
                color: current
                    ? color
                    : (isDark ? Colors.white70 : const Color(0xFF333842)),
                fontSize: 13,
                fontWeight: current ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              '起点 ${formatEnergy(start)} · 配额 ${formatEnergy(quota)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark ? Colors.white54 : const Color(0xFF64748B),
                fontSize: 11,
                fontFamily: 'Roboto Mono, monospace',
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '日限 ${formatEnergy(dailyCap)}',
            style: TextStyle(
              color: current
                  ? color
                  : (isDark ? Colors.white38 : const Color(0xFF94A3B8)),
              fontSize: 11,
              fontFamily: 'Roboto Mono, monospace',
            ),
          ),
        ],
      ),
    );
  }

  // ======== Tab 3: 仙府 ========

  Widget _buildXianfuTab(Color tc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final info = _system.getCurrentRealmInfo();
    final streak = _system.getStreakInfo();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildThemePreferenceCard(tc, isDark),
          const SizedBox(height: 12),
          _buildBodyParameterCard(tc, isDark),
          const SizedBox(height: 12),
          _buildLocalDataCard(tc, isDark, info, streak),
          const SizedBox(height: 12),
          _buildExerciseStatsCard(tc, isDark),
          const SizedBox(height: 12),
          _buildManageCard(tc, isDark),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildThemePreferenceCard(Color tc, bool isDark) {
    return BaseCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _xianfuSectionTitle(Icons.palette_outlined, '主题偏好', tc, isDark),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.wb_sunny_outlined),
                  label: Text('日常'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.nightlight_round),
                  label: Text('修炼'),
                ),
              ],
              selected: {widget.themeProvider.value},
              onSelectionChanged: (selection) {
                HapticFeedback.selectionClick();
                _setThemeMode(selection.first);
              },
              style: ButtonStyle(
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) return tc;
                  return isDark ? Colors.white60 : const Color(0xFF64748B);
                }),
                side: WidgetStatePropertyAll(
                  BorderSide(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.16)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyParameterCard(Color tc, bool isDark) {
    return BaseCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tc.withValues(alpha: isDark ? 0.14 : 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.monitor_weight_outlined, color: tc),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '身体参数',
                  style: TextStyle(
                    color: isDark ? Colors.white70 : const Color(0xFF333842),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_system.bodyWeight.toStringAsFixed(1)} kg',
                  style: TextStyle(
                    color: tc,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto Mono, monospace',
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _showBodyWeightDialog,
            icon: const Icon(Icons.edit_outlined),
            tooltip: '编辑体重',
            color: tc,
          ),
        ],
      ),
    );
  }

  Widget _buildLocalDataCard(
    Color tc,
    bool isDark,
    RealmInfo info,
    StreakInfo streak,
  ) {
    return BaseCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _xianfuSectionTitle(Icons.storage_outlined, '本地数据', tc, isDark),
          const SizedBox(height: 12),
          _xianfuDataRow(
            '当前修为',
            info.displayName,
            Icons.bolt_outlined,
            tc,
            isDark,
          ),
          _xianfuDataRow(
            '总灵力',
            formatEnergy(_system.totalSpiritEnergy),
            Icons.auto_awesome,
            tc,
            isDark,
          ),
          _xianfuDataRow(
            '今日灵力',
            '${formatEnergy(_system.todaySpiritEnergy)} / ${formatEnergy(info.dailyCap)}',
            Icons.today_outlined,
            tc,
            isDark,
          ),
          _xianfuDataRow(
            '修炼记录',
            '${_system.history.length} 条',
            Icons.history,
            tc,
            isDark,
          ),
          _xianfuDataRow(
            '连续修炼',
            '${streak.consecutiveDays} 天 · +${streak.bonusPercent}',
            Icons.local_fire_department_outlined,
            tc,
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseStatsCard(Color tc, bool isDark) {
    final stats = ExerciseStats(_system.history);
    final catSummary = stats.categorySummary();
    final daily7 = stats.dailyEnergyLast7Days();
    final distribution = stats.exerciseDistribution();
    final hasData = stats.totalWorkouts > 0;

    return BaseCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _xianfuSectionTitle(Icons.bar_chart_outlined, '运动统计', tc, isDark),
          if (!hasData)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  '暂无运动记录，开始修炼吧！',
                  style: TextStyle(
                    color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                    fontSize: 14,
                  ),
                ),
              ),
            )
          else ...[
            const SizedBox(height: 12),
            // 分类汇总 — 四格
            Row(
              children: catSummary.map((cat) {
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: tc.withValues(alpha: isDark ? 0.12 : 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          cat.totalEnergy > 0 ? formatEnergy(cat.totalEnergy) : '-',
                          style: TextStyle(
                            color: tc,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Roboto Mono, monospace',
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${cat.label}${cat.count}次',
                          style: TextStyle(
                            color: isDark ? Colors.white.withValues(alpha: 0.5) : const Color(0xFF64748B),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            // 近7天趋势
            Text(
              '近7天灵力',
              style: TextStyle(
                color: isDark ? Colors.white60 : const Color(0xFF64748B),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 80,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: daily7.map((d) {
                  final maxEnergy = daily7.map((e) => e.energy).reduce((a, b) => a > b ? a : b);
                  final barH = maxEnergy > 0 ? (d.energy / maxEnergy * 36).clamp(2.0, 36.0) : 2.0;
                  final isToday = d.date == DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (d.energy > 0)
                            Text(
                              d.energy.toString(),
                              maxLines: 1,
                              style: TextStyle(fontSize: 8, color: tc, fontWeight: FontWeight.w600),
                            ),
                          const SizedBox(height: 2),
                          Container(
                            height: barH,
                            decoration: BoxDecoration(
                              color: isToday ? tc : tc.withValues(alpha: isDark ? 0.5 : 0.35),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${d.date.month}/${d.date.day}',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 8,
                              color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (distribution.length >= 2) ...[
              const SizedBox(height: 14),
              // 热门项目
              Text(
                '热门项目',
                style: TextStyle(
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ...distribution.map((d) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            d.exerciseName,
                            style: TextStyle(
                              color: isDark ? Colors.white70 : const Color(0xFF333842),
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            '${d.count}次 · ${formatEnergy(d.totalEnergy)}灵力',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: tc,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Roboto Mono, monospace',
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildManageCard(Color tc, bool isDark) {
    return BaseCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _xianfuSectionTitle(
            Icons.admin_panel_settings_outlined,
            '数据管理',
            tc,
            isDark,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _openAdmin,
              icon: const Icon(Icons.lock_outline),
              label: const Text('管理面板'),
              style: OutlinedButton.styleFrom(
                foregroundColor: tc,
                side: BorderSide(color: tc.withValues(alpha: 0.45)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _xianfuSectionTitle(
    IconData icon,
    String title,
    Color tc,
    bool isDark,
  ) {
    return Row(
      children: [
        Icon(icon, color: tc, size: 18),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            color: isDark ? Colors.white70 : const Color(0xFF333842),
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _xianfuDataRow(
    String label,
    String value,
    IconData icon,
    Color tc,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(
            icon,
            color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
            size: 17,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: isDark ? Colors.white54 : const Color(0xFF64748B),
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: label == '当前修为'
                    ? tc
                    : (isDark ? Colors.white70 : const Color(0xFF333842)),
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFamily: label == '总灵力' || label == '今日灵力'
                    ? 'Roboto Mono, monospace'
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showBodyWeightDialog() async {
    final ctrl = TextEditingController(
      text: _system.bodyWeight.toStringAsFixed(1),
    );
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) {
        String? error;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: const Text('身体参数'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: '体重（kg）',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    errorText: error,
                  ),
                  onSubmitted: (_) {
                    final parsed = _parseBodyWeight(ctrl.text);
                    if (parsed == null) {
                      setDialogState(() => error = '请输入 20-300 之间的数值');
                      return;
                    }
                    Navigator.pop(ctx, parsed);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () {
                  final parsed = _parseBodyWeight(ctrl.text);
                  if (parsed == null) {
                    setDialogState(() => error = '请输入 20-300 之间的数值');
                    return;
                  }
                  Navigator.pop(ctx, parsed);
                },
                child: const Text('保存'),
              ),
            ],
          ),
        );
      },
    );
    if (result == null || !mounted) return;
    setState(() => _system.bodyWeight = result);
    await _saveData();
  }

  double? _parseBodyWeight(String raw) {
    final value = double.tryParse(raw.trim());
    if (value == null || value < 20 || value > 300) return null;
    return double.parse(value.toStringAsFixed(1));
  }
}
