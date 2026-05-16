import 'package:flutter/material.dart';
import '../models/cultivation_config.dart';
import '../models/cultivation_system.dart';
import '../models/exercise_config.dart';

class AdminScreen extends StatefulWidget {
  final CultivationSystem system;
  const AdminScreen({super.key, required this.system});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late TextEditingController _totalCtrl;
  late TextEditingController _todayCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _streakCtrl;
  late TextEditingController _bonusCtrl;

  @override
  void initState() {
    super.initState();
    _totalCtrl = TextEditingController(text: widget.system.totalSpiritEnergy.toString());
    _todayCtrl = TextEditingController(text: widget.system.todaySpiritEnergy.toString());
    _weightCtrl = TextEditingController(text: widget.system.bodyWeight.toString());
    _streakCtrl = TextEditingController(text: widget.system.consecutiveDays.toString());
    _bonusCtrl = TextEditingController(text: widget.system.streakBonus.toString());
  }

  @override
  void dispose() {
    _syncFromFields();
    _totalCtrl.dispose();
    _todayCtrl.dispose();
    _weightCtrl.dispose();
    _streakCtrl.dispose();
    _bonusCtrl.dispose();
    super.dispose();
  }

  void _syncFromFields() {
    widget.system.totalSpiritEnergy = int.tryParse(_totalCtrl.text) ?? widget.system.totalSpiritEnergy;
    widget.system.todaySpiritEnergy = int.tryParse(_todayCtrl.text) ?? widget.system.todaySpiritEnergy;
    widget.system.bodyWeight = double.tryParse(_weightCtrl.text) ?? widget.system.bodyWeight;
    widget.system.consecutiveDays = int.tryParse(_streakCtrl.text) ?? widget.system.consecutiveDays;
    widget.system.streakBonus = double.tryParse(_bonusCtrl.text) ?? widget.system.streakBonus;
    widget.system.streakBonus = CultivationConfig.streakBonus(widget.system.consecutiveDays);
  }

  void _apply({bool showMsg = false}) {
    _syncFromFields();
    if (showMsg && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ 数据已更新'), backgroundColor: Colors.green, duration: Duration(seconds: 1)),
      );
    }
    setState(() {});
  }

  Future<bool> _confirm(String title, String msg, {Color color = Colors.orange}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1A0A2E) : const Color(0xFFF8FAFC),
        title: Text(title, style: TextStyle(color: color, fontSize: 16)),
        content: Text(msg, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('确认', style: TextStyle(color: color))),
        ],
      ),
    );
    return ok == true;
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('✓ $msg'), backgroundColor: Colors.green, duration: const Duration(seconds: 1)),
    );
  }

  Future<void> _resetToday() async {
    if (!await _confirm('重置今日灵力', '确认将今日修炼灵力清零？')) return;
    widget.system.todaySpiritEnergy = 0;
    _todayCtrl.text = '0';
    setState(() {});
    _showSuccess('今日灵力已清零');
  }

  Future<void> _addTestHistory() async {
    if (!await _confirm('添加测试记录', '确认添加一条测试修炼记录？')) return;
    widget.system.history.insert(0, ExerciseRecord(
      exerciseName: '测试修炼', baseEnergy: 100, actualEnergy: 50,
      summary: '管理员测试数据', timestamp: DateTime.now(),
    ));
    if (widget.system.history.length > 100) widget.system.history.removeLast();
    setState(() {});
    _showSuccess('测试记录已添加');
  }

  Future<void> _simulateBreakthrough() async {
    final info = widget.system.getCurrentRealmInfo();
    if (info.isMaxLevel) { _showSuccess('已是大乘圆满，无需突破'); return; }
    final nextRealmName = CultivationConfig.realmNames[info.realmIndex + 1];
    if (!await _confirm('模拟突破', '确认突破到 $nextRealmName？\n总灵力将设为 ${formatEnergy(CultivationConfig.cumulativeForRealmStart(info.realmIndex + 1))}')) return;
    final nextRealm = CultivationConfig.cumulativeForRealmStart(info.realmIndex + 1);
    widget.system.totalSpiritEnergy = nextRealm;
    _totalCtrl.text = nextRealm.toString();
    setState(() {});
    _showSuccess('已突破至$nextRealmName');
  }

  Future<void> _resetAll() async {
    if (!await _confirm('清除全部数据', '此操作不可撤销！\n将删除所有修炼数据和记录。', color: Colors.red)) return;
    widget.system.totalSpiritEnergy = 0;
    widget.system.todaySpiritEnergy = 0;
    widget.system.history.clear();
    widget.system.consecutiveDays = 0;
    widget.system.streakBonus = 0;
    _totalCtrl.text = '0'; _todayCtrl.text = '0'; _streakCtrl.text = '0'; _bonusCtrl.text = '0';
    setState(() {});
    _showSuccess('全部数据已清除');
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.system.getCurrentRealmInfo();
    final streak = widget.system.getStreakInfo();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () { _apply(); Navigator.of(context).pop(); },
        ),
        title: const Text('管理面板'),
        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        actions: [
          IconButton(icon: const Icon(Icons.check), tooltip: '应用修改', onPressed: () => _apply(showMsg: true)),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: isDark ? const [Color(0xFF1E293B), Color(0xFF0F172A)] : const [Color(0xFFF8FAFC), Color(0xFFE8EEF4)],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _section('当前状态', [
              _row('境界', info.displayName),
              _row('总灵力', formatEnergy(widget.system.totalSpiritEnergy)),
              _row('今日灵力', '${formatEnergy(widget.system.todaySpiritEnergy)} / ${formatEnergy(info.dailyCap)}'),
              _row('连续打卡', '${streak.consecutiveDays} 天 · 加成 ${streak.bonusPercent}'),
              _row('历史记录', '${widget.system.history.length} 条'),
            ]),
            const SizedBox(height: 16),
            _section('数据编辑', [
              _field('总灵力', _totalCtrl),
              _field('今日灵力', _todayCtrl),
              _field('体重 (kg)', _weightCtrl),
              _field('连续天数', _streakCtrl),
              _field('道心加成', _bonusCtrl),
            ]),
            const SizedBox(height: 16),
            _section('快捷操作', [
              _btn('重置今日灵力', _resetToday, Colors.orange),
              _btn('添加测试记录', _addTestHistory, Colors.blue),
              _btn('模拟突破到下一境界', _simulateBreakthrough, Colors.green),
              _btn('清除全部数据', _resetAll, Colors.red),
            ]),
            const SizedBox(height: 16),
            _section('境界速查表', [
              LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: constraints.maxWidth),
                      child: DataTable(
                        columnSpacing: constraints.maxWidth < 380 ? 8 : 16,
                        headingTextStyle: TextStyle(color: isDark ? Colors.deepPurple[200] : const Color(0xFF475569), fontSize: 12, fontWeight: FontWeight.bold),
                        dataTextStyle: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF334155), fontSize: 12),
                        headingRowColor: WidgetStateProperty.all(isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9)),
                        columns: const [
                          DataColumn(label: Text('境界')),
                          DataColumn(label: Text('配额'), numeric: true),
                          DataColumn(label: Text('累计起点'), numeric: true),
                          DataColumn(label: Text('上限/日'), numeric: true),
                        ],
                        rows: [
                          for (int i = 0; i <= 8; i++)
                            DataRow(cells: [
                              DataCell(Text(CultivationConfig.realmNames[i])),
                              DataCell(Text(formatEnergy(CultivationConfig.realmQuota(i)))),
                              DataCell(Text(formatEnergy(CultivationConfig.cumulativeForRealmStart(i)))),
                              DataCell(Text(formatEnergy(CultivationConfig.dailySpiritCap(i)))),
                            ]),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFFFFFFF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(color: isDark ? Colors.deepPurple[200] : const Color(0xFF475569), fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...children,
        ]),
      ),
    );
  }

  Widget _row(String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.5) : const Color(0xFF64748B), fontSize: 13)),
        Flexible(child: Text(value, style: TextStyle(color: isDark ? Colors.white70 : const Color(0xFF334155), fontSize: 13), textAlign: TextAlign.end)),
      ]),
    );
  }

  Widget _field(String label, TextEditingController ctrl) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        SizedBox(width: 68, child: Text(label, style: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.5) : const Color(0xFF64748B), fontSize: 12))),
        Expanded(
          child: TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(color: isDark ? Colors.white : const Color(0xFF333842), fontSize: 14),
            decoration: InputDecoration(
              filled: true,
              fillColor: isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF1F5F9),
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.deepPurple),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _btn(String label, Future<void> Function() onTap, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color.withValues(alpha: 0.5)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: Text(label),
        ),
      ),
    );
  }
}
