import 'dart:convert';

import '../../../core/utils/json_helpers.dart';
import '../mock_collections.dart';

/// The local backend's "database": JSON tables loaded from `assets/mock/`.
///
/// Holds plain decoded JSON (never domain entities) - exactly what a real
/// backend would persist. [reset] reloads the pristine seed.
class JsonStore {
  JsonStore._(this._rawSeed) {
    _loadFromSeed();
  }

  /// [read] returns the raw text of an asset path (rootBundle.loadString in the app).
  static Future<JsonStore> load(Future<String> Function(String path) read) async {
    final raw = <String, String>{};
    for (final c in mockCollections) {
      raw[c.name] = await read(c.assetPath);
    }
    raw['settings'] = await read('assets/mock/settings.json');
    raw['credentials'] = await read(demoPasswordAsset);
    return JsonStore._(raw);
  }

  final Map<String, String> _rawSeed;
  final Map<String, List<Json>> _tables = {};
  final Map<String, Json> _settings = {};

  /// Demo credentials: everyone shares [_defaultPassword] until they change it.
  String _defaultPassword = 'Demo@123';
  final Map<String, String> _passwordOverrides = {};

  static final Map<String, CollectionSpec> _specs = {for (final c in mockCollections) c.name: c};

  CollectionSpec? spec(String name) => _specs[name];
  bool isSettings(String name) => settingsDocuments.contains(name);

  void _loadFromSeed() {
    _tables.clear();
    _settings.clear();
    for (final c in mockCollections) {
      final rows = jsonDecode(_rawSeed[c.name]!) as List;
      _tables[c.name] = [for (final r in rows) Map<String, dynamic>.from(r as Map)];
    }
    _passwordOverrides.clear();
    _defaultPassword = (jsonDecode(_rawSeed['credentials']!) as Map)['defaultPassword'] as String;
    final settings = jsonDecode(_rawSeed['settings']!) as Map;
    for (final e in settings.entries) {
      _settings[e.key as String] = Map<String, dynamic>.from(e.value as Map);
    }
  }

  void reset() => _loadFromSeed();

  Map<String, int> counts() => {for (final e in _tables.entries) e.key: e.value.length};

  // ---------------------------------------------------------------- queries

  /// json-server style: `?field=value` equality filters (comma = OR),
  /// `_sort`, `_order=asc|desc`, `_limit`.
  List<Json> query(CollectionSpec spec, Map<String, String> params) {
    var rows = _tables[spec.name]!.where((row) {
      for (final e in params.entries) {
        if (e.key.startsWith('_')) continue;
        final wanted = e.value.split(',');
        if (!wanted.contains('${row[e.key]}')) return false;
      }
      return true;
    }).toList();

    final sort = params['_sort'];
    if (sort != null) {
      int cmp(Json a, Json b) {
        final x = a[sort], y = b[sort];
        if (x is Comparable && y is Comparable) return x.compareTo(y);
        return '$x'.compareTo('$y');
      }

      rows.sort(cmp);
      if (params['_order'] == 'desc') rows = rows.reversed.toList();
    }
    final limit = int.tryParse(params['_limit'] ?? '');
    if (limit != null && limit < rows.length) rows = rows.sublist(0, limit);
    return rows;
  }

  Json? find(CollectionSpec spec, String id) {
    for (final r in _tables[spec.name]!) {
      if ('${r[spec.idField]}' == id) return r;
    }
    return null;
  }

  // -------------------------------------------------------------- mutations

  /// Inserts a record, assigning the id / human number when absent.
  /// Returns null if a record with the same id already exists.
  Json? insert(CollectionSpec spec, Json body) {
    final record = Map<String, dynamic>.from(body);
    final idValue = record[spec.idField];
    if (idValue == null || idValue == '') {
      if (spec.idPrefix == null) {
        throw FormatException('"${spec.idField}" is required for ${spec.name}');
      }
      record[spec.idField] = _nextId(spec);
    } else if (find(spec, '$idValue') != null) {
      return null;
    }
    _completeNumber(spec, record);
    _tables[spec.name]!.add(record);
    return record;
  }

  Json? replace(CollectionSpec spec, String id, Json body) {
    final table = _tables[spec.name]!;
    final i = table.indexWhere((r) => '${r[spec.idField]}' == id);
    if (i < 0) return null;
    final record = Map<String, dynamic>.from(body)..[spec.idField] = table[i][spec.idField];
    table[i] = record;
    return record;
  }

  Json? patch(CollectionSpec spec, String id, Json fields) {
    final existing = find(spec, id);
    if (existing == null) return null;
    existing
      ..addAll(fields)
      ..[spec.idField] = existing[spec.idField];
    return existing;
  }

  bool remove(CollectionSpec spec, String id) {
    final before = _tables[spec.name]!.length;
    _tables[spec.name]!.removeWhere((r) => '${r[spec.idField]}' == id);
    return _tables[spec.name]!.length < before;
  }

  // ------------------------------------------------------------------ auth

  /// Read-only view of a whole table (used by purpose-built endpoints).
  List<Json> rows(String table) => List.unmodifiable(_tables[table] ?? const <Json>[]);

  Json? userByEmail(String email) {
    final wanted = email.trim().toLowerCase();
    for (final u in _tables['users']!) {
      if ('${u['email']}'.toLowerCase() == wanted) return u;
    }
    return null;
  }

  /// Sign-in by email or by mobile number (last ten digits must match).
  Json? userByLogin(String loginId) {
    if (loginId.contains('@')) return userByEmail(loginId);
    String digits(Object? v) {
      final d = '$v'.replaceAll(RegExp(r'[^0-9]'), '');
      return d.length > 10 ? d.substring(d.length - 10) : d;
    }

    final wanted = digits(loginId);
    if (wanted.length < 10) return null;
    final matches = _tables['users']!.where((u) => digits(u['phone']) == wanted).toList();
    return matches.length == 1 ? matches.first : null;
  }

  bool passwordMatches(String userId, String password) =>
      (_passwordOverrides[userId] ?? _defaultPassword) == password;

  void setPassword(String userId, String password) => _passwordOverrides[userId] = password;

  String get defaultPassword => _defaultPassword;

  Json? setting(String name) => _settings[name];

  Json putSetting(String name, Json body) => _settings[name] = Map<String, dynamic>.from(body);

  // ---------------------------------------------------------------- helpers

  String _nextId(CollectionSpec spec) {
    final prefix = spec.idPrefix!;
    final re = RegExp('^${RegExp.escape(prefix)}-?(\\d+)\$');
    var max = 0;
    for (final r in _tables[spec.name]!) {
      final m = re.firstMatch('${r[spec.idField]}');
      if (m != null) {
        final n = int.parse(m.group(1)!);
        if (n > max) max = n;
      }
    }
    return '$prefix-${(max + 1).toString().padLeft(3, '0')}';
  }

  /// Blank number (or a bare prefix like `DEMO-RFND-`) -> next in sequence.
  void _completeNumber(CollectionSpec spec, Json record) {
    final field = spec.numberField;
    if (field == null) return;
    final given = record[field] as String?;
    final blank = given == null || given.isEmpty;
    if (!blank && !given.endsWith('-')) return;
    final prefix = blank ? spec.numberPrefix! : given;
    var max = 0;
    for (final r in _tables[spec.name]!) {
      final v = r[field];
      if (v is String && v.startsWith(prefix)) {
        final n = int.tryParse(v.substring(prefix.length));
        if (n != null && n > max) max = n;
      }
    }
    record[field] = '$prefix${(max + 1).toString().padLeft(4, '0')}';
  }
}
