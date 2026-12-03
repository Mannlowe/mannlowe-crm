/// JSON object as decoded from the API.
typedef Json = Map<String, dynamic>;

T enumByName<T extends Enum>(List<T> values, Object? name, {T? fallback}) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  if (fallback != null) return fallback;
  throw FormatException('Unknown ${T.toString()} value: $name');
}

DateTime dateOf(Object? v) => DateTime.parse(v as String);
DateTime? dateOrNull(Object? v) => v == null ? null : DateTime.parse(v as String);
String? isoOrNull(DateTime? d) => d?.toIso8601String();
