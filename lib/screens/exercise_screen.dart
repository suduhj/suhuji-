import 'package:flutter/material.dart';
import '../models/exercise_config.dart';

class ExerciseScreen extends StatefulWidget {
  const ExerciseScreen({super.key});

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  ExerciseDefinition? _selected;
  final ScrollController _scrollController = ScrollController();

  // 通用
  final _distanceCtrl = TextEditingController();
  final _groupsCtrl = TextEditingController(text: '1');
  final _weightCtrl = TextEditingController(text: '0');
  final _durationCtrl = TextEditingController();
  final _frequencyCtrl = TextEditingController();
  FormQuality _formQuality = FormQuality.normal;

  // 配速：时分秒
  final _paceHoursCtrl = TextEditingController(text: '0');
  final _paceMinutesCtrl = TextEditingController();
  final _paceSecondsCtrl = TextEditingController();

  double _previewEnergy = 0;

  @override
  void dispose() {
    _distanceCtrl.dispose();
    _groupsCtrl.dispose();
    _weightCtrl.dispose();
    _durationCtrl.dispose();
    _frequencyCtrl.dispose();
    _paceHoursCtrl.dispose();
    _paceMinutesCtrl.dispose();
    _paceSecondsCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _select(ExerciseDefinition ex) {
    setState(() {
      _selected = ex;
      _previewEnergy = 0;
      _distanceCtrl.clear();
      _groupsCtrl.text = '1';
      _weightCtrl.text = '0';
      _durationCtrl.clear();
      _frequencyCtrl.clear();
      _paceHoursCtrl.text = '0';
      _paceMinutesCtrl.clear();
      _paceSecondsCtrl.clear();
      _formQuality = FormQuality.normal;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  double _readPace() {
    final h = int.tryParse(_paceHoursCtrl.text) ?? 0;
    final m = int.tryParse(_paceMinutesCtrl.text) ?? 0;
    final s = int.tryParse(_paceSecondsCtrl.text) ?? 0;
    if (h == 0 && m == 0 && s == 0) return 0; // 未输入 = 使用标准配速
    return TimeUtil.toDecimalMinutes(h, m, s);
  }

  void _recalculate() {
    if (_selected == null) return;
    final input = _buildInput();
    final energy = ExerciseCalculator.calculateBaseEnergy(input);
    setState(() => _previewEnergy = energy);
  }

  ExerciseInput _buildInput() {
    final ex = _selected!;
    final distance = double.tryParse(_distanceCtrl.text) ?? 0;
    final groups = int.tryParse(_groupsCtrl.text) ?? 1;
    final weight = double.tryParse(_weightCtrl.text) ?? 0;
    final duration = double.tryParse(_durationCtrl.text) ?? 0;
    final freq = double.tryParse(_frequencyCtrl.text) ?? 0;

    return ExerciseInput(
      exercise: ex,
      distance: distance,
      actualPace: _readPace(),
      actualFrequency: freq,
      groups: groups.clamp(1, 100),
      extraWeight: weight.clamp(0, 500),
      formQuality: _formQuality,
      durationMinutes: duration,
    );
  }

  void _confirm() {
    if (_selected == null || _previewEnergy <= 0) return;
    Navigator.pop(context, _buildInput());
  }

  @override
  Widget build(BuildContext context) {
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
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCategorySection('有氧竞速', ExerciseCategory.cardio),
                      const SizedBox(height: 12),
                      _buildCategorySection('高频爆发', ExerciseCategory.burst),
                      const SizedBox(height: 12),
                      _buildCategorySection('力量抗阻', ExerciseCategory.strength),
                      const SizedBox(height: 12),
                      _buildCategorySection('静力耐力', ExerciseCategory.endurance),
                      const SizedBox(height: 24),
                      if (_selected != null) _buildInputSection(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white70),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
          const Text('选择修炼方式',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildCategorySection(String title, ExerciseCategory category) {
    final exercises = ExerciseDefinition.all.where((e) => e.category == category).toList();
    if (exercises.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13, fontWeight: FontWeight.w600)),
        ),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: exercises.map((e) => _buildChip(e)).toList(),
        ),
      ],
    );
  }

  Widget _buildChip(ExerciseDefinition ex) {
    final isSel = _selected?.name == ex.name;
    return GestureDetector(
      onTap: () => _select(ex),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: isSel ? Theme.of(context).colorScheme.secondary.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSel ? Theme.of(context).colorScheme.secondary.withValues(alpha: 0.6) : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ex.icon, size: 14, color: isSel ? Theme.of(context).colorScheme.secondary : Colors.white60),
            const SizedBox(width: 3),
            Text(ex.name,
                style: TextStyle(color: isSel ? Theme.of(context).colorScheme.secondary : Colors.white70, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildInputSection() {
    final ex = _selected!;
    return Card(
      color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(ex.icon, color: Theme.of(context).colorScheme.secondary, size: 22),
              const SizedBox(width: 8),
              Expanded(child: Text('${ex.name} · ${ex.description}',
                  style: TextStyle(color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.8), fontSize: 13))),
            ]),
            const SizedBox(height: 16),
            ..._buildCategoryFields(ex),
            if (ex.category == ExerciseCategory.strength || ex.category == ExerciseCategory.endurance) ...[
              const SizedBox(height: 12),
              _buildFormSelector(),
            ],
            if (_previewEnergy > 0) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.bolt, color: Theme.of(context).colorScheme.secondary, size: 20),
                  const SizedBox(width: 6),
                  const Text('基础灵力：', style: TextStyle(color: Colors.white70)),
                  Text(_previewEnergy.toStringAsFixed(1),
                      style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontSize: 20, fontWeight: FontWeight.bold)),
                ]),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text('（不含道心加成与边际递减）',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 11)),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity, height: 48,
                child: ElevatedButton(
                  onPressed: _confirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.secondary, foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('完成修炼', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildCategoryFields(ExerciseDefinition ex) {
    switch (ex.category) {
      case ExerciseCategory.cardio:
        final isSwim = ex.name == '游泳';
        return [
          _buildField('距离（${ex.unitLabel}）', _distanceCtrl,
              hint: isSwim ? '如 10（即1000米）' : '如 5（即5公里，不是5000米）',
              onChanged: _recalculate),
          const SizedBox(height: 14),
          _buildPaceInput(ex),
        ];

      case ExerciseCategory.burst:
        return [
          _buildField('实际频次（次/分钟）', _frequencyCtrl,
              hint: '标准${ex.standardFrequency?.toStringAsFixed(0) ?? "—"}次/分钟，范围30~300',
              onChanged: _recalculate),
        ];

      case ExerciseCategory.strength:
        return [
          _buildField('组数（每组10次）', _groupsCtrl,
              hint: '如 3（1~50组）', onChanged: _recalculate, isInt: true),
          const SizedBox(height: 12),
          _buildField('额外负重（公斤）', _weightCtrl,
              hint: '哑铃/杠铃额外重量（0~300），0=自重', onChanged: _recalculate),
        ];

      case ExerciseCategory.endurance:
        return [
          _buildField('持续时间（分钟）', _durationCtrl,
              hint: '如 2（0.5~60分钟）', onChanged: _recalculate),
        ];
    }
  }

  /// 配速时分秒输入
  Widget _buildPaceInput(ExerciseDefinition ex) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('实际配速（分钟:秒/${ex.unitLabel}）',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12)),
        const SizedBox(height: 6),
        Row(
          children: [
            SizedBox(
              width: 50,
              child: TextField(
                controller: _paceMinutesCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: '分',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25), fontSize: 13),
                  filled: true, fillColor: Colors.white.withValues(alpha: 0.05),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Theme.of(context).colorScheme.secondary),
                  ),
                ),
                onChanged: (_) => _recalculate(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(':', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 18)),
            ),
            SizedBox(
              width: 50,
              child: TextField(
                controller: _paceSecondsCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: '秒',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25), fontSize: 13),
                  filled: true, fillColor: Colors.white.withValues(alpha: 0.05),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Theme.of(context).colorScheme.secondary),
                  ),
                ),
                onChanged: (_) => _recalculate(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '标准 ${_formatPaceHint(ex.standardPace!)}/${ex.unitLabel}，留空默认',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 11),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatPaceHint(double decimalMinutes) {
    final parts = TimeUtil.fromDecimalMinutes(decimalMinutes);
    if (parts[0] > 0) {
      return '${parts[0]}时${parts[1]}分${parts[2]}秒';
    }
    if (parts[1] > 0 && parts[2] > 0) return '${parts[1]}分${parts[2]}秒';
    if (parts[1] > 0) return '${parts[1]}分';
    return '${parts[2]}秒';
  }

  Widget _buildField(String label, TextEditingController ctrl,
      {String? hint, VoidCallback? onChanged, bool isInt = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: isInt ? TextInputType.number : const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: InputDecoration(
            hintText: hint, hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25), fontSize: 13),
            filled: true, fillColor: Colors.white.withValues(alpha: 0.05),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Theme.of(context).colorScheme.secondary),
            ),
          ),
          onChanged: (_) => onChanged?.call(),
        ),
      ],
    );
  }

  Widget _buildFormSelector() {
    return Row(
      children: [
        Text('动作标准度：', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12)),
        const SizedBox(width: 8),
        ...FormQuality.values.map((q) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(q.label, style: const TextStyle(fontSize: 12)),
                selected: _formQuality == q,
                onSelected: (sel) {
                  if (sel) { setState(() => _formQuality = q); _recalculate(); }
                },
                selectedColor: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.3),
                backgroundColor: Colors.white.withValues(alpha: 0.05),
                checkmarkColor: Theme.of(context).colorScheme.secondary,
                labelStyle: TextStyle(color: _formQuality == q ? Theme.of(context).colorScheme.secondary : Colors.white60),
                side: BorderSide(color: _formQuality == q ? Theme.of(context).colorScheme.secondary : Colors.white.withValues(alpha: 0.15)),
              ),
            )),
      ],
    );
  }
}
