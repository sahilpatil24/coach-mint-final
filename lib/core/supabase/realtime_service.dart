import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_client.dart';

/// Provides a real-time stream of new alerts for the current user.
/// Flutter subscribes to this so the Alerts tab updates instantly
/// the moment the Python agent writes a new alert.
final alertsRealtimeProvider = StreamProvider.autoDispose((ref) {
  return supabase
      .from('alerts')
      .stream(primaryKey: ['id'])
      .eq('user_id', currentUserId)
      .order('triggered_at', ascending: false)
      .limit(50);
});

/// Provides a real-time stream of the latest financial snapshot.
final latestSnapshotRealtimeProvider = StreamProvider.autoDispose((ref) {
  return supabase
      .from('financial_snapshots')
      .stream(primaryKey: ['id'])
      .eq('user_id', currentUserId)
      .order('snapshot_date', ascending: false)
      .limit(1);
});

/// Real-time unread alerts count for badge
final unreadAlertsCountProvider = StreamProvider.autoDispose<int>((ref) {
  final stream = ref.watch(alertsRealtimeProvider);
  return stream.when(
    data: (alerts) {
      final count = alerts.where((a) => a['is_read'] == false).length;
      return Stream.value(count);
    },
    loading: () => Stream.value(0),
    error: (_, __) => Stream.value(0),
  );
});