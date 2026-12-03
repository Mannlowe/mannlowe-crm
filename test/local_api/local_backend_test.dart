import 'dart:io';

import 'package:fimer_care/core/errors/failures.dart';
import 'package:fimer_care/core/network/api_client.dart';
import 'package:fimer_care/core/network/remote_collection.dart';
import 'package:fimer_care/features/tickets/data/models/ticket_json.dart';
import 'package:fimer_care/features/tickets/domain/entities/ticket.dart';
import 'package:fimer_care/shared/enums/ticket_enums.dart';
import 'package:fimer_care/shared/fixtures/local_api/local_backend.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads the real seed JSON straight from disk (rootBundle is unavailable to
/// plain `dart` isolates in some runners; this keeps the test hermetic).
Future<String> _readAsset(String path) => File(path).readAsString();

Future<(LocalBackend, ApiClient)> _boot({required bool loopback}) async {
  final backend = await LocalBackend.start(
    readAsset: _readAsset,
    preferLoopback: loopback,
    latency: Duration.zero,
    enforceAuth: false,
  );
  return (
    backend,
    ApiClient(baseUri: backend.baseUri, httpClient: backend.client),
  );
}

void main() {
  for (final loopback in [false, true]) {
    final label = loopback ? 'loopback socket' : 'in-process';
    group('Local API over $label', () {
      late LocalBackend backend;
      late ApiClient api;
      late RemoteCollection<Ticket> tickets;

      setUp(() async {
        // flutter_test blocks real sockets in widget tests; allow them for the loopback run.
        if (loopback) HttpOverrides.global = null;
        final booted = await _boot(loopback: loopback);
        backend = booted.$1;
        api = booted.$2;
        tickets = RemoteCollection<Ticket>(
          api,
          'tickets',
          decode: TicketJson.decode,
          encode: TicketJson.encode,
        );
      });
      tearDown(() => backend.close());

      test('uses the expected transport', () {
        expect(backend.transport, loopback ? 'loopback' : 'in-process');
        if (loopback) expect(backend.baseUri.host, '127.0.0.1');
      });

      test('lists seeded tickets and decodes them into entities', () async {
        final all = await tickets.list();
        expect(all, hasLength(30));
        expect(all.first.number, 'FC-1001');
      });

      test('filters with query parameters (comma = OR)', () async {
        final open = await tickets.list(where: {'status': 'open'});
        expect(open, hasLength(3));
        final two = await tickets.list(where: {'status': 'open,assigned'});
        expect(two, hasLength(4));
      });

      test('server assigns id and human-readable number on create', () async {
        final seed = (await tickets.list()).first;
        final created = await tickets.create(
          Ticket(
            id: '',
            number: '',
            orgId: seed.orgId,
            assetId: seed.assetId,
            createdBy: seed.createdBy,
            title: 'New fault',
            description: 'd',
            categoryId: seed.categoryId,
            priority: TicketPriority.low,
            status: TicketStatus.open,
            createdAt: seed.createdAt,
            updatedAt: seed.createdAt,
            slaDueAt: seed.slaDueAt,
          ),
        );
        expect(created.id, 'tkt-031');
        expect(created.number, 'FC-1031');
        expect(await tickets.list(), hasLength(31));
      });

      test('update (PUT) persists and 404s map to NotFoundFailure', () async {
        final t = await tickets.get('tkt-027');
        final updated = await tickets.update(
          t.id,
          t.copyWith(status: TicketStatus.assigned),
        );
        expect(updated.status, TicketStatus.assigned);
        expect((await tickets.get('tkt-027')).status, TicketStatus.assigned);
        expect(tickets.get('tkt-999'), throwsA(isA<NotFoundFailure>()));
        expect(await tickets.find('tkt-999'), isNull);
      });

      test('mutations notify once per batch', () async {
        var notifications = 0;
        api.onMutation = () => notifications++;
        await api.batch(() async {
          await tickets.patch('tkt-027', {'escalated': true});
          await tickets.patch('tkt-029', {'escalated': true});
        });
        expect(notifications, 1);
        await tickets.patch('tkt-030', {'escalated': true});
        expect(notifications, 2);
      });

      test('reset restores the pristine seed', () async {
        await tickets.remove('tkt-001');
        expect(await tickets.list(), hasLength(29));
        await api.post('_meta/reset', {});
        expect(await tickets.list(), hasLength(30));
      });

      test('request log records traffic', () async {
        await tickets.list();
        expect(backend.log.entries.first.path, contains('/api/v1/tickets'));
        expect(backend.log.entries.first.status, 200);
      });
    });
  }
}
