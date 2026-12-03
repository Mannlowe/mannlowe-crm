import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_client.dart';
import '../shared/fixtures/local_api/local_backend.dart';
import '../shared/providers/app_providers.dart';
import 'app.dart';
import 'theme/app_theme.dart';

/// Starts the in-app local API (JSON seed served over HTTP) and runs the app.
///
/// On Android / iOS / desktop the API listens on a loopback socket; on web it
/// is bridged in-process. Either way the app only ever speaks HTTP to it, so
/// replacing it with a real backend means changing the base URL.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final backend = await LocalBackend.start();
    final api = ApiClient(baseUri: backend.baseUri, httpClient: backend.client);
    runApp(
      ProviderScope(
        // Failed loads surface as retry states instead of silent background retries.
        retry: (_, _) => null,
        overrides: [
          apiClientProvider.overrideWithValue(api),
          localBackendProvider.overrideWithValue(backend),
        ],
        child: const FimerCareApp(),
      ),
    );
  } catch (error, stack) {
    debugPrint('Startup failed: $error\n$stack');
    runApp(_StartupFailed(error));
  }
}

class _StartupFailed extends StatelessWidget {
  const _StartupFailed(this.error);
  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('FIMER Care could not start its local data service.\n\n$error', textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}
