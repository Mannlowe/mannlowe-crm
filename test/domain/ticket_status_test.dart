import 'package:fimer_care/shared/enums/ticket_enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TicketStatus transition table', () {
    test('happy path is reachable step by step', () {
      const path = [
        TicketStatus.open,
        TicketStatus.assigned,
        TicketStatus.accepted,
        TicketStatus.scheduled,
        TicketStatus.enRoute,
        TicketStatus.onSite,
        TicketStatus.inProgress,
        TicketStatus.repairCompleted,
        TicketStatus.pendingClosure,
        TicketStatus.closed,
      ];
      for (var i = 0; i < path.length - 1; i++) {
        expect(
          path[i].canTransitionTo(path[i + 1]),
          isTrue,
          reason: '${path[i]} -> ${path[i + 1]}',
        );
      }
    });

    test('the KT progress stages can be walked with inspection and testing', () {
      const path = [
        TicketStatus.onSite,
        TicketStatus.inspection,
        TicketStatus.inProgress,
        TicketStatus.waitingParts,
        TicketStatus.inProgress,
        TicketStatus.testing,
        TicketStatus.repairCompleted,
      ];
      for (var i = 0; i < path.length - 1; i++) {
        expect(path[i].canTransitionTo(path[i + 1]), isTrue, reason: '${path[i]} -> ${path[i + 1]}');
      }
      expect(TicketStatus.testing.canTransitionTo(TicketStatus.inProgress), isTrue, reason: 'a failed test goes back to repair');
      expect(TicketStatus.inspection.allowsSiteWork && TicketStatus.testing.allowsEvidence, isTrue);
    });

    test('terminal statuses have no exits', () {
      expect(TicketStatus.closed.allowedNext, isEmpty);
      expect(TicketStatus.cancelled.allowedNext, isEmpty);
      for (final s in TicketStatus.values) {
        expect(
          s.canTransitionTo(s),
          isFalse,
          reason: 'no self transitions ($s)',
        );
      }
    });

    test('cannot skip scheduling or acceptance', () {
      expect(
        TicketStatus.open.canTransitionTo(TicketStatus.scheduled),
        isFalse,
      );
      expect(
        TicketStatus.assigned.canTransitionTo(TicketStatus.scheduled),
        isFalse,
      );
      expect(
        TicketStatus.assigned.canTransitionTo(TicketStatus.inProgress),
        isFalse,
      );
      expect(
        TicketStatus.scheduled.canTransitionTo(TicketStatus.onSite),
        isFalse,
      );
      expect(
        TicketStatus.inProgress.canTransitionTo(TicketStatus.closed),
        isFalse,
      );
      expect(
        TicketStatus.repairCompleted.canTransitionTo(TicketStatus.closed),
        isFalse,
      );
    });

    test('waiting for parts only toggles with in progress', () {
      expect(
        TicketStatus.inProgress.canTransitionTo(TicketStatus.waitingParts),
        isTrue,
      );
      expect(TicketStatus.waitingParts.allowedNext, {TicketStatus.inProgress});
    });

    test(
      'a rejected assignment can send the job back to the queue; work in the field cannot be cancelled',
      () {
        expect(
          TicketStatus.assigned.canTransitionTo(TicketStatus.open),
          isTrue,
        );
        for (final s in [
          TicketStatus.enRoute,
          TicketStatus.onSite,
          TicketStatus.inspection,
          TicketStatus.inProgress,
          TicketStatus.waitingParts,
          TicketStatus.testing,
          TicketStatus.repairCompleted,
          TicketStatus.pendingClosure,
        ]) {
          expect(
            s.canTransitionTo(TicketStatus.cancelled),
            isFalse,
            reason: '$s',
          );
        }
      },
    );

    test('derived flags agree with the lifecycle', () {
      expect(TicketStatus.values.where((s) => s.isTerminal), {
        TicketStatus.closed,
        TicketStatus.cancelled,
      });
      expect(
        TicketStatus.onSite.allowsSiteWork &&
            TicketStatus.waitingParts.allowsSiteWork,
        isTrue,
      );
      expect(TicketStatus.scheduled.allowsSiteWork, isFalse);
      expect(TicketStatus.repairCompleted.allowsEvidence, isTrue);
      expect(TicketStatus.repairCompleted.allowsSiteWork, isFalse);
      expect(TicketStatus.pendingClosure.isFieldActive, isFalse);
    });
  });
}
