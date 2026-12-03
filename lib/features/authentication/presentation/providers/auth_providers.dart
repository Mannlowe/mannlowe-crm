import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/providers/app_providers.dart';
import '../../domain/entities/app_user.dart';

/// Public demo-account directory behind the "choose a demo role" screen.
/// Fetched from the local API's open `auth/demo-accounts` endpoint - the
/// password is shared and shown on screen (DEMO ONLY).
final demoAccountsProvider = FutureProvider.autoDispose<List<AppUser>>(
  (ref) => ref.watch(servicesProvider).auth.demoAccounts(),
);
