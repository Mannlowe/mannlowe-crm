import 'package:flutter/foundation.dart';

class ApiLogEntry {
  const ApiLogEntry({
    required this.at,
    required this.method,
    required this.path,
    required this.status,
    required this.millis,
  });

  final DateTime at;
  final String method;
  final String path;
  final int status;
  final int millis;
}

/// Ring buffer of recent requests, shown in the Admin "Local API" console.
class RequestLog extends ChangeNotifier {
  RequestLog({this.capacity = 200});

  final int capacity;
  final List<ApiLogEntry> _entries = [];

  List<ApiLogEntry> get entries => List.unmodifiable(_entries);
  int get total => _total;
  int _total = 0;

  void add(ApiLogEntry e) {
    _total++;
    _entries.insert(0, e);
    if (_entries.length > capacity) _entries.removeLast();
    notifyListeners();
  }
}
