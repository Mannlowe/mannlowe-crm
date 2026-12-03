import 'package:flutter/material.dart';

import '../../shared/enums/workflow_enums.dart';

/// Icon for a service category's `iconKey` (see `assets/mock/categories.json`).
IconData categoryIcon(String? iconKey) => switch (iconKey) {
      'bolt' => Icons.bolt_rounded,
      'wifi' => Icons.wifi_tethering_rounded,
      'battery' => Icons.battery_charging_full_rounded,
      'ev' => Icons.ev_station_rounded,
      'build' => Icons.build_circle_outlined,
      'install' => Icons.solar_power_rounded,
      _ => Icons.miscellaneous_services_outlined,
    };

IconData notificationIcon(NotificationType t) => switch (t) {
      NotificationType.ticket => Icons.confirmation_number_outlined,
      NotificationType.assignment => Icons.person_add_alt_1_outlined,
      NotificationType.payment => Icons.payments_outlined,
      NotificationType.approval => Icons.fact_check_outlined,
      NotificationType.inventory => Icons.inventory_2_outlined,
      NotificationType.chat => Icons.chat_bubble_outline_rounded,
      NotificationType.system => Icons.info_outline_rounded,
    };

IconData activityIcon(ActivityKind k) => switch (k) {
      ActivityKind.created => Icons.add_circle_outline_rounded,
      ActivityKind.statusChange => Icons.swap_horiz_rounded,
      ActivityKind.assignment => Icons.person_add_alt_1_outlined,
      ActivityKind.scheduling => Icons.event_available_outlined,
      ActivityKind.work => Icons.build_outlined,
      ActivityKind.evidence => Icons.photo_camera_outlined,
      ActivityKind.parts => Icons.settings_input_component_outlined,
      ActivityKind.expense => Icons.receipt_long_outlined,
      ActivityKind.rma => Icons.assignment_return_outlined,
      ActivityKind.closure => Icons.task_alt_rounded,
      ActivityKind.payment => Icons.payments_outlined,
      ActivityKind.escalation => Icons.priority_high_rounded,
      ActivityKind.estimate => Icons.request_quote_outlined,
      ActivityKind.invoice => Icons.receipt_outlined,
      ActivityKind.feedback => Icons.star_outline_rounded,
      ActivityKind.call => Icons.videocam_outlined,
      ActivityKind.note => Icons.sticky_note_2_outlined,
    };
