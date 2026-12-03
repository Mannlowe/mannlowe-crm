/// Demo time source. Seed data is anchored at [kDemoEpoch]; the clock then
/// advances in real time so new events always sort after seeded ones and
/// tests can inject a fixed clock.
final kDemoEpoch = DateTime(2026, 12, 3, 9, 0);

abstract class Clock {
  DateTime now();
}

class DemoClock implements Clock {
  DemoClock({DateTime? start}) : _start = start ?? kDemoEpoch;
  final DateTime _start;
  final Stopwatch _sw = Stopwatch()..start();

  @override
  DateTime now() => _start.add(_sw.elapsed);
}

class FixedClock implements Clock {
  FixedClock(this._now);
  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration d) => _now = _now.add(d);
}
