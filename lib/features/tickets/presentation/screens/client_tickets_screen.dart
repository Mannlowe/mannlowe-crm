import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/ticket_list_view.dart';
import '../widgets/ticket_search.dart';

/// Client "Tickets" tab: every service request of the client's organisation.
class ClientTicketsScreen extends ConsumerWidget {
  const ClientTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final canCreate = ref.can(Permission.createTicket);
    return TabPage(
      title: 'Tickets',
      subtitle: d.orgName(s.user.orgId),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => context.push(Routes.newTicket),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New request'),
            )
          : null,
      children: [
        TicketListView(
          tickets: d.ticketsFor(s),
          data: d,
          quickFilters: TicketQuickFilter.client,
          showClient: false,
          advancedFilters: false,
          emptyTitle: 'No service requests yet',
          emptyMessage: 'Raise a request and follow every update right here.',
          emptyActionLabel: canCreate ? 'New request' : null,
          onEmptyAction: canCreate ? () => context.push(Routes.newTicket) : null,
        ),
      ],
    );
  }
}
