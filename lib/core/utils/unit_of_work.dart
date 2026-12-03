/// Groups several repository writes into one logical operation so the UI
/// refreshes once when the whole workflow finishes (not after every call).
///
/// Domain code depends on this interface only; the data layer decides what a
/// "unit" means (the API client defers its change notification).
abstract interface class UnitOfWork {
  Future<T> run<T>(Future<T> Function() work);
}

/// For tests / pure in-memory use.
class NoopUnitOfWork implements UnitOfWork {
  const NoopUnitOfWork();
  @override
  Future<T> run<T>(Future<T> Function() work) => work();
}
