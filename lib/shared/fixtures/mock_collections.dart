/// Registry of the REST collections exposed by the local API server.
/// Shared by the JSON seed generator (`tool/generate_mock_json.dart`) and the
/// server so file names, ids and numbering can never drift apart.
class CollectionSpec {
  const CollectionSpec(
    this.name, {
    this.idField = 'id',
    this.idPrefix,
    this.numberField,
    this.numberPrefix,
  });

  /// URL segment, also the JSON asset name: `/api/v1/<name>` <-> `assets/mock/<name>.json`.
  final String name;

  /// Primary-key field. Most use `id`; a few are naturally keyed (userId, ticketId, priority).
  final String idField;

  /// New ids are `<prefix>-<n+1>`; null when the client always supplies the key.
  final String? idPrefix;

  /// Human-readable sequence assigned by the server when blank (e.g. `FC-1031`).
  final String? numberField;
  final String? numberPrefix;

  String get assetPath => 'assets/mock/$name.json';
}

const mockCollections = <CollectionSpec>[
  CollectionSpec('users', idPrefix: 'u'),
  CollectionSpec('organizations', idPrefix: 'org'),
  CollectionSpec('equipment', idPrefix: 'a'),
  CollectionSpec('tickets', idPrefix: 'tkt', numberField: 'number', numberPrefix: 'FC-'),
  CollectionSpec('activity', idPrefix: 'act'),
  CollectionSpec('attachments', idPrefix: 'att'),
  CollectionSpec('assignments', idPrefix: 'asg'),
  CollectionSpec('technicians', idField: 'userId'),
  CollectionSpec('visits', idPrefix: 'vis'),
  CollectionSpec('work-logs', idPrefix: 'log'),
  CollectionSpec('evidence', idPrefix: 'evd'),
  CollectionSpec('expenses', idPrefix: 'exp'),
  CollectionSpec('estimates', idPrefix: 'est', numberField: 'number', numberPrefix: 'EST-'),
  CollectionSpec('invoices', idPrefix: 'inv', numberField: 'number', numberPrefix: 'INV-2026-'),
  CollectionSpec('payments', idPrefix: 'pay', numberField: 'reference', numberPrefix: 'DEMO-TXN-'),
  CollectionSpec('payment-allocations', idPrefix: 'alc'),
  CollectionSpec('refunds', idPrefix: 'rfd', numberField: 'reference', numberPrefix: 'DEMO-RFND-'),
  CollectionSpec('parts', idPrefix: 'prt'),
  CollectionSpec('part-usages', idPrefix: 'use'),
  CollectionSpec('rma', idPrefix: 'rma', numberField: 'number', numberPrefix: 'RMA-'),
  CollectionSpec('closures', idField: 'ticketId'),
  CollectionSpec('feedback', idPrefix: 'fbk'),
  CollectionSpec('call-requests', idPrefix: 'cal', numberField: 'meetingId', numberPrefix: 'FCM-'),
  CollectionSpec('conversations', idPrefix: 'cnv'),
  CollectionSpec('messages', idPrefix: 'msg'),
  CollectionSpec('notifications', idPrefix: 'ntf'),
  CollectionSpec('audit-logs', idPrefix: 'aud'),
  CollectionSpec('categories', idPrefix: 'cat'),
  CollectionSpec('sla-policies', idField: 'priority'),
];

/// Singleton documents served at `/api/v1/settings/<name>`.
const settingsDocuments = ['billing', 'role-permissions', 'workflow'];

/// Demo-only credential seed (never a real secret): every account uses this
/// password until it is changed through the change-password endpoint.
const demoPasswordAsset = 'assets/mock/credentials.json';
