/// Admin-configurable workflow rules ("where configured" in the KT).
class WorkflowSettings {
  const WorkflowSettings({
    this.blockDuplicateTickets = true,
    this.warnOutOfWarranty = true,
    this.requireClosureImages = true,
    this.requirePartRemarks = false,
    this.requireEstimateBeforeClosure = true,
  });

  final bool blockDuplicateTickets;
  final bool warnOutOfWarranty;
  final bool requireClosureImages;
  final bool requirePartRemarks;
  final bool requireEstimateBeforeClosure;

  WorkflowSettings copyWith({
    bool? blockDuplicateTickets,
    bool? warnOutOfWarranty,
    bool? requireClosureImages,
    bool? requirePartRemarks,
    bool? requireEstimateBeforeClosure,
  }) =>
      WorkflowSettings(
        blockDuplicateTickets: blockDuplicateTickets ?? this.blockDuplicateTickets,
        warnOutOfWarranty: warnOutOfWarranty ?? this.warnOutOfWarranty,
        requireClosureImages: requireClosureImages ?? this.requireClosureImages,
        requirePartRemarks: requirePartRemarks ?? this.requirePartRemarks,
        requireEstimateBeforeClosure: requireEstimateBeforeClosure ?? this.requireEstimateBeforeClosure,
      );
}
