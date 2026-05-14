import 'dart:convert';
import 'dart:io';

class LocalStorage {
  static final LocalStorage _instance = LocalStorage._();
  factory LocalStorage() => _instance;
  LocalStorage._();

  Map<String, dynamic> _cache = {};
  bool _loaded = false;
  String? _filePath;

  String get _resolvePath {
    if (_filePath != null) return _filePath!;
    String base;
    if (Platform.isWindows) {
      base = '${Platform.environment['APPDATA'] ?? Platform.environment['HOME'] ?? '.'}/xiuxian_app';
    } else if (Platform.isMacOS) {
      base = '${Platform.environment['HOME'] ?? '.'}/Library/Application Support/xiuxian_app';
    } else if (Platform.isLinux) {
      base = '${Platform.environment['HOME'] ?? '.'}/.local/share/xiuxian_app';
    } else {
      // Android — use temp dir as writable fallback
      try {
        base = '${Directory.systemTemp.path}/xiuxian_app';
      } catch (_) {
        base = '.';
      }
    }
    try {
      final dir = Directory(base);
      if (!dir.existsSync()) dir.createSync(recursive: true);
      _filePath = '${dir.path}/xiuxian_data.json';
    } catch (_) {
      _filePath = 'xiuxian_data.json';
    }
    return _filePath!;
  }

  void _ensureLoaded() {
    if (_loaded) return;
    try {
      final file = File(_resolvePath);
      if (file.existsSync()) {
        _cache = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      }
    } catch (_) {
      _cache = {};
    }
    _loaded = true;
  }

  Future<void> _save() async {
    try {
      await File(_resolvePath).writeAsString(jsonEncode(_cache));
    } catch (_) {
      // 存储失败不影响功能，仅内存保留
    }
  }

  int getIntSync(String key, {int defaultValue = 0}) {
    _ensureLoaded();
    return _cache[key] as int? ?? defaultValue;
  }

  String? getStringSync(String key) {
    _ensureLoaded();
    return _cache[key] as String?;
  }

  Future<void> setInt(String key, int value) async {
    _ensureLoaded();
    _cache[key] = value;
    await _save();
  }

  Future<void> setString(String key, String value) async {
    _ensureLoaded();
    _cache[key] = value;
    await _save();
  }
}
