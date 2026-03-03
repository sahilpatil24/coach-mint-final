import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/supabase/supabase_client.dart';
import 'models.dart';

// ════════════════════════════════════════════════════════════════
// UserRepository
// ════════════════════════════════════════════════════════════════

class UserRepository {
  Future<UserProfile?> getProfile(String userId) async {
    final data = await supabase
        .from('user_profile')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    return data != null ? UserProfile.fromMap(data) : null;
  }

  Future<void> upsertProfile(Map<String, dynamic> data) async {
    await supabase.from('user_profile').upsert(data);
  }

  Future<void> completeOnboarding(String userId) async {
    await supabase
        .from('user_profile')
        .update({'onboarding_complete': true}).eq('user_id', userId);
  }
}

final userRepoProvider = Provider<UserRepository>((ref) => UserRepository());

// ════════════════════════════════════════════════════════════════
// TransactionRepository
// ════════════════════════════════════════════════════════════════

class TransactionRepository {
  Future<List<TransactionModel>> getRecent({int limit = 30}) async {
    final data = await supabase
        .from('transactions')
        .select()
        .eq('user_id', currentUserId)
        .order('transaction_date', ascending: false)
        .limit(limit);
    return data.map((e) => TransactionModel.fromMap(e)).toList();
  }

  Future<void> addManual({
    required String type,
    required double amount,
    required String categoryTop,
    String? categorySub,
    String? merchant,
    String source = 'manual_cash',
  }) async {
    await supabase.from('transactions').insert({
      'user_id': currentUserId,
      'type': type,
      'amount': amount,
      'category_top': categoryTop,
      'category_sub': categorySub,
      'merchant': merchant,
      'source': source,
      'parse_confidence': 1.0,
      'needs_review': false,
      'transaction_date': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateCategory(
      String txId, String categoryTop, String? categorySub) async {
    await supabase.from('transactions').update({
      'category_top': categoryTop,
      'category_sub': categorySub,
    }).eq('id', txId);
  }

  /// Get spending breakdown for current week
  Future<Map<String, double>> getWeeklyBreakdown() async {
    final weekStart = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1));
    final data = await supabase
        .from('transactions')
        .select('category_top, amount')
        .eq('user_id', currentUserId)
        .eq('type', 'debit')
        .gte('transaction_date', weekStart.toIso8601String());

    final breakdown = <String, double>{
      'needs': 0,
      'wants': 0,
      'savings': 0,
      'other': 0,
    };
    for (final row in data) {
      final cat = row['category_top'] as String? ?? 'other';
      final amt = (row['amount'] as num).toDouble();
      breakdown[cat] = (breakdown[cat] ?? 0) + amt;
    }
    return breakdown;
  }
}

final transactionRepoProvider =
Provider<TransactionRepository>((ref) => TransactionRepository());

// ════════════════════════════════════════════════════════════════
// BillRepository
// ════════════════════════════════════════════════════════════════

class BillRepository {
  Future<List<BillModel>> getBills() async {
    final data = await supabase
        .from('bills')
        .select()
        .eq('user_id', currentUserId)
        .eq('is_paid', false)
        .order('due_date');
    return data.map((e) => BillModel.fromMap(e)).toList();
  }

  Future<void> addBill({
    required String name,
    required double amount,
    required DateTime dueDate,
    bool isRecurring = false,
    String? recurrencePeriod,
  }) async {
    await supabase.from('bills').insert({
      'user_id': currentUserId,
      'name': name,
      'amount': amount,
      'due_date': dueDate.toIso8601String().split('T')[0],
      'is_recurring': isRecurring,
      'recurrence_period': recurrencePeriod,
    });
  }

  Future<void> markPaid(String billId) async {
    await supabase.from('bills').update({
      'is_paid': true,
      'paid_at': DateTime.now().toIso8601String(),
    }).eq('id', billId);
  }

  Future<void> deleteBill(String billId) async {
    await supabase.from('bills').delete().eq('id', billId);
  }
}

final billRepoProvider = Provider<BillRepository>((ref) => BillRepository());

// ════════════════════════════════════════════════════════════════
// GoalRepository
// ════════════════════════════════════════════════════════════════

class GoalRepository {
  Future<List<GoalModel>> getGoals() async {
    final data = await supabase
        .from('goals')
        .select()
        .eq('user_id', currentUserId)
        .neq('status', 'achieved')
        .order('is_emergency_fund', ascending: false);
    return data.map((e) => GoalModel.fromMap(e)).toList();
  }

  Future<void> addGoal({
    required String name,
    required double targetAmount,
    DateTime? deadline,
    bool isEmergencyFund = false,
  }) async {
    await supabase.from('goals').insert({
      'user_id': currentUserId,
      'name': name,
      'target_amount': targetAmount,
      'saved_amount': 0,
      'deadline': deadline?.toIso8601String().split('T')[0],
      'is_emergency_fund': isEmergencyFund,
      'status': 'in_progress',
    });
  }

  Future<void> deleteGoal(String goalId) async {
    await supabase.from('goals').delete().eq('id', goalId);
  }
}

final goalRepoProvider = Provider<GoalRepository>((ref) => GoalRepository());

// ════════════════════════════════════════════════════════════════
// SnapshotRepository
// ════════════════════════════════════════════════════════════════

class SnapshotRepository {
  Future<FinancialSnapshot?> getLatest() async {
    final data = await supabase
        .from('financial_snapshots')
        .select()
        .eq('user_id', currentUserId)
        .order('snapshot_date', ascending: false)
        .limit(1)
        .maybeSingle();
    return data != null ? FinancialSnapshot.fromMap(data) : null;
  }

  Future<List<FinancialSnapshot>> getLast30Days() async {
    final since = DateTime.now().subtract(const Duration(days: 30));
    final data = await supabase
        .from('financial_snapshots')
        .select()
        .eq('user_id', currentUserId)
        .gte('snapshot_date', since.toIso8601String().split('T')[0])
        .order('snapshot_date');
    return data.map((e) => FinancialSnapshot.fromMap(e)).toList();
  }
}

final snapshotRepoProvider =
Provider<SnapshotRepository>((ref) => SnapshotRepository());

// ════════════════════════════════════════════════════════════════
// AlertRepository
// ════════════════════════════════════════════════════════════════

class AlertRepository {
  Future<List<AlertModel>> getAlerts({int limit = 50}) async {
    final data = await supabase
        .from('alerts')
        .select()
        .eq('user_id', currentUserId)
        .order('triggered_at', ascending: false)
        .limit(limit);
    return data.map((e) => AlertModel.fromMap(e)).toList();
  }

  Future<void> markRead(String alertId) async {
    await supabase
        .from('alerts')
        .update({'is_read': true}).eq('id', alertId);
  }

  Future<void> markAllRead() async {
    await supabase
        .from('alerts')
        .update({'is_read': true})
        .eq('user_id', currentUserId)
        .eq('is_read', false);
  }
}

final alertRepoProvider =
Provider<AlertRepository>((ref) => AlertRepository());

// ════════════════════════════════════════════════════════════════
// WelfareRepository
// ════════════════════════════════════════════════════════════════

class WelfareRepository {
  Future<List<WelfareMatch>> getMatches() async {
    final data = await supabase
        .from('welfare_matches')
        .select('*, welfare_schemes(*)')
        .eq('user_id', currentUserId)
        .eq('is_dismissed', false)
        .order('matched_at', ascending: false);
    return data.map((e) => WelfareMatch.fromMap(e)).toList();
  }

  Future<void> markApplied(String matchId) async {
    await supabase
        .from('welfare_matches')
        .update({'is_applied': true}).eq('id', matchId);
  }

  Future<void> dismiss(String matchId) async {
    await supabase
        .from('welfare_matches')
        .update({'is_dismissed': true}).eq('id', matchId);
  }
}

final welfareRepoProvider =
Provider<WelfareRepository>((ref) => WelfareRepository());

// ════════════════════════════════════════════════════════════════
// SummaryRepository
// ════════════════════════════════════════════════════════════════

class SummaryRepository {
  Future<List<WeeklySummary>> getSummaries({int limit = 10}) async {
    final data = await supabase
        .from('weekly_summaries')
        .select()
        .eq('user_id', currentUserId)
        .order('week_start', ascending: false)
        .limit(limit);
    return data.map((e) => WeeklySummary.fromMap(e)).toList();
  }
}

final summaryRepoProvider =
Provider<SummaryRepository>((ref) => SummaryRepository());