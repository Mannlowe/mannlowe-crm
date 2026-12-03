/// Domain-level failures. Screens show [message] directly.
sealed class AppFailure implements Exception {
  const AppFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// A user input did not pass validation (e.g. rejection without a reason).
class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

/// A business rule forbids the operation (e.g. illegal ticket transition).
class RuleViolation extends AppFailure {
  const RuleViolation(super.message);
}

class NotFoundFailure extends AppFailure {
  const NotFoundFailure(super.message);
}

/// Simulated gateway decline - never a real transaction.
class SimulatedPaymentFailure extends AppFailure {
  const SimulatedPaymentFailure(super.message);
}

/// Transport-level problem talking to the API (server down, 5xx, bad payload).
class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message);
}

/// Wrong credentials, disabled account, or action not permitted.
class AuthFailure extends AppFailure {
  const AuthFailure(super.message);
}

/// The session token is missing or expired; the app must return to login.
class SessionExpiredFailure extends AppFailure {
  const SessionExpiredFailure(super.message);
}
