/// The five FIMER Care roles. Demo-level UI access control only; real
/// authorisation must be enforced by the backend later.
enum UserRole {
  client('Client', 'client'),
  manager('Manager', 'manager'),
  admin('Admin', 'admin'),
  supervisor('Admin Supervisor', 'supervisor'),
  technician('Technician', 'technician');

  const UserRole(this.label, this.slug);
  final String label;
  final String slug;

  static UserRole fromSlug(String slug) =>
      UserRole.values.firstWhere((r) => r.slug == slug, orElse: () => UserRole.client);
}
