// ═══════════════════════════════════════════════════════════════
// shared/models/user_model.dart
// ═══════════════════════════════════════════════════════════════

class UserModel {
  final String id;
  final String phoneHash;
  final String incomeType;
  final String? fcmToken;
  final DateTime createdAt;

  const UserModel({
    required this.id,
    required this.phoneHash,
    required this.incomeType,
    this.fcmToken,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
    id: map['id'],
    phoneHash: map['phone_hash'],
    incomeType: map['income_type'],
    fcmToken: map['fcm_token'],
    createdAt: DateTime.parse(map['created_at']),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'phone_hash': phoneHash,
    'income_type': incomeType,
    'fcm_token': fcmToken,
    'created_at': createdAt.toIso8601String(),
  };
}

// ═══════════════════════════════════════════════════════════════
// UserProfile
// ═══════════════════════════════════════════════════════════════

class UserProfile {
  final String userId;
  final double startingBalance;
  final double currentWallet;
  final DateTime? nextIncomeDate;
  final double? expectedIncome;
  final String incomeFrequency;
  final String? incomeSourceLabel;
  final bool onboardingComplete;

  const UserProfile({
    required this.userId,
    required this.startingBalance,
    required this.currentWallet,
    this.nextIncomeDate,
    this.expectedIncome,
    required this.incomeFrequency,
    this.incomeSourceLabel,
    required this.onboardingComplete,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
    userId: map['user_id'],
    startingBalance: (map['starting_balance'] as num).toDouble(),
    currentWallet: (map['current_wallet'] as num).toDouble(),
    nextIncomeDate: map['next_income_date'] != null
        ? DateTime.parse(map['next_income_date'])
        : null,
    expectedIncome: map['expected_income'] != null
        ? (map['expected_income'] as num).toDouble()
        : null,
    incomeFrequency: map['income_frequency'] ?? 'monthly',
    incomeSourceLabel: map['income_source_label'],
    onboardingComplete: map['onboarding_complete'] ?? false,
  );
}

// ═══════════════════════════════════════════════════════════════
// Transaction
// ═══════════════════════════════════════════════════════════════

class TransactionModel {
  final String id;
  final String userId;
  final String type; // credit | debit
  final double amount;
  final double? walletBalanceAfter;
  final double? smsBalance;
  final String categoryTop;
  final String? categorySub;
  final String? merchant;
  final String source;
  final double? parseConfidence;
  final bool needsReview;
  final DateTime transactionDate;

  const TransactionModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    this.walletBalanceAfter,
    this.smsBalance,
    required this.categoryTop,
    this.categorySub,
    this.merchant,
    required this.source,
    this.parseConfidence,
    required this.needsReview,
    required this.transactionDate,
  });

  factory TransactionModel.fromMap(Map<String, dynamic> map) => TransactionModel(
    id: map['id'],
    userId: map['user_id'],
    type: map['type'],
    amount: (map['amount'] as num).toDouble(),
    walletBalanceAfter: map['wallet_balance_after'] != null
        ? (map['wallet_balance_after'] as num).toDouble()
        : null,
    smsBalance: map['sms_balance'] != null
        ? (map['sms_balance'] as num).toDouble()
        : null,
    categoryTop: map['category_top'] ?? 'uncategorised',
    categorySub: map['category_sub'],
    merchant: map['merchant'],
    source: map['source'],
    parseConfidence: map['parse_confidence'] != null
        ? (map['parse_confidence'] as num).toDouble()
        : null,
    needsReview: map['needs_review'] ?? false,
    transactionDate: DateTime.parse(map['transaction_date']),
  );
}

// ═══════════════════════════════════════════════════════════════
// Bill
// ═══════════════════════════════════════════════════════════════

class BillModel {
  final String id;
  final String userId;
  final String name;
  final double amount;
  final DateTime dueDate;
  final bool isRecurring;
  final String? recurrencePeriod;
  final bool isPaid;
  final DateTime? paidAt;
  final String guardStatus; // covered | at_risk | unknown

  const BillModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.amount,
    required this.dueDate,
    required this.isRecurring,
    this.recurrencePeriod,
    required this.isPaid,
    this.paidAt,
    required this.guardStatus,
  });

  factory BillModel.fromMap(Map<String, dynamic> map) => BillModel(
    id: map['id'],
    userId: map['user_id'],
    name: map['name'],
    amount: (map['amount'] as num).toDouble(),
    dueDate: DateTime.parse(map['due_date']),
    isRecurring: map['is_recurring'] ?? false,
    recurrencePeriod: map['recurrence_period'],
    isPaid: map['is_paid'] ?? false,
    paidAt: map['paid_at'] != null ? DateTime.parse(map['paid_at']) : null,
    guardStatus: map['guard_status'] ?? 'unknown',
  );

  int get daysUntilDue => dueDate.difference(DateTime.now()).inDays;
}

// ═══════════════════════════════════════════════════════════════
// Goal
// ═══════════════════════════════════════════════════════════════

class GoalModel {
  final String id;
  final String userId;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final DateTime? deadline;
  final bool isEmergencyFund;
  final String status;
  final double? dailyNeeded;

  const GoalModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    this.deadline,
    required this.isEmergencyFund,
    required this.status,
    this.dailyNeeded,
  });

  factory GoalModel.fromMap(Map<String, dynamic> map) => GoalModel(
    id: map['id'],
    userId: map['user_id'],
    name: map['name'],
    targetAmount: (map['target_amount'] as num).toDouble(),
    savedAmount: (map['saved_amount'] as num).toDouble(),
    deadline: map['deadline'] != null ? DateTime.parse(map['deadline']) : null,
    isEmergencyFund: map['is_emergency_fund'] ?? false,
    status: map['status'] ?? 'in_progress',
    dailyNeeded: map['daily_needed'] != null
        ? (map['daily_needed'] as num).toDouble()
        : null,
  );

  double get progressPercent =>
      targetAmount > 0 ? (savedAmount / targetAmount).clamp(0.0, 1.0) : 0;
}

// ═══════════════════════════════════════════════════════════════
// Financial Snapshot
// ═══════════════════════════════════════════════════════════════

class FinancialSnapshot {
  final String id;
  final String userId;
  final DateTime snapshotDate;
  final double walletBalance;
  final double upcomingBillsTotal;
  final double avgDailyExpense;
  final double essentialDailyExpense;
  final double safeToSpendPerDay;
  final double survivalDays;
  final int resilienceScore;
  final String resilienceLabel;
  final String incomeTrend;
  final List<String> riskFlags;
  final List<Map<String, dynamic>> balanceCurve14d;

  const FinancialSnapshot({
    required this.id,
    required this.userId,
    required this.snapshotDate,
    required this.walletBalance,
    required this.upcomingBillsTotal,
    required this.avgDailyExpense,
    required this.essentialDailyExpense,
    required this.safeToSpendPerDay,
    required this.survivalDays,
    required this.resilienceScore,
    required this.resilienceLabel,
    required this.incomeTrend,
    required this.riskFlags,
    required this.balanceCurve14d,
  });

  factory FinancialSnapshot.fromMap(Map<String, dynamic> map) {
    return FinancialSnapshot(
      id: map['id'],
      userId: map['user_id'],
      snapshotDate: DateTime.parse(map['snapshot_date']),
      walletBalance: (map['wallet_balance'] as num?)?.toDouble() ?? 0,
      upcomingBillsTotal: (map['upcoming_bills_total'] as num?)?.toDouble() ?? 0,
      avgDailyExpense: (map['avg_daily_expense'] as num?)?.toDouble() ?? 0,
      essentialDailyExpense:
      (map['essential_daily_expense'] as num?)?.toDouble() ?? 0,
      safeToSpendPerDay:
      (map['safe_to_spend_per_day'] as num?)?.toDouble() ?? 0,
      survivalDays: (map['survival_days'] as num?)?.toDouble() ?? 0,
      resilienceScore: (map['resilience_score'] as num?)?.toInt() ?? 0,
      resilienceLabel: map['resilience_label'] ?? 'FRAGILE',
      incomeTrend: map['income_trend'] ?? 'stable',
      riskFlags: (map['risk_flags'] as List?)?.cast<String>() ?? [],
      balanceCurve14d:
      (map['balance_curve_14d'] as List?)?.cast<Map<String, dynamic>>() ??
          [],
    );
  }

  /// Fallback snapshot for when no data is available
  factory FinancialSnapshot.empty(String userId) => FinancialSnapshot(
    id: 'empty',
    userId: userId,
    snapshotDate: DateTime.now(),
    walletBalance: 0,
    upcomingBillsTotal: 0,
    avgDailyExpense: 0,
    essentialDailyExpense: 0,
    safeToSpendPerDay: 0,
    survivalDays: 0,
    resilienceScore: 0,
    resilienceLabel: 'FRAGILE',
    incomeTrend: 'stable',
    riskFlags: [],
    balanceCurve14d: [],
  );
}

// ═══════════════════════════════════════════════════════════════
// Alert
// ═══════════════════════════════════════════════════════════════

class AlertModel {
  final String id;
  final String userId;
  final String alertType;
  final String severity;
  final String title;
  final String message;
  final bool isRead;
  final DateTime triggeredAt;

  const AlertModel({
    required this.id,
    required this.userId,
    required this.alertType,
    required this.severity,
    required this.title,
    required this.message,
    required this.isRead,
    required this.triggeredAt,
  });

  factory AlertModel.fromMap(Map<String, dynamic> map) => AlertModel(
    id: map['id'],
    userId: map['user_id'],
    alertType: map['alert_type'],
    severity: map['severity'],
    title: map['title'],
    message: map['message'],
    isRead: map['is_read'] ?? false,
    triggeredAt: DateTime.parse(map['triggered_at']),
  );
}

// ═══════════════════════════════════════════════════════════════
// Welfare Scheme
// ═══════════════════════════════════════════════════════════════

class WelfareMatch {
  final String id;
  final String userId;
  final String schemeId;
  final String schemeName;
  final String schemeDescription;
  final List<String> documents;
  final String? applyUrl;
  final bool isApplied;
  final bool isDismissed;
  final DateTime matchedAt;

  const WelfareMatch({
    required this.id,
    required this.userId,
    required this.schemeId,
    required this.schemeName,
    required this.schemeDescription,
    required this.documents,
    this.applyUrl,
    required this.isApplied,
    required this.isDismissed,
    required this.matchedAt,
  });

  factory WelfareMatch.fromMap(Map<String, dynamic> map) {
    final scheme = map['welfare_schemes'] as Map<String, dynamic>? ?? {};
    final docs = scheme['documents'];
    List<String> docsList = [];
    if (docs is List) docsList = docs.cast<String>();

    return WelfareMatch(
      id: map['id'],
      userId: map['user_id'],
      schemeId: map['scheme_id'],
      schemeName: scheme['name'] ?? '',
      schemeDescription: scheme['description'] ?? '',
      documents: docsList,
      applyUrl: scheme['apply_url'],
      isApplied: map['is_applied'] ?? false,
      isDismissed: map['is_dismissed'] ?? false,
      matchedAt: DateTime.parse(map['matched_at']),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Weekly Summary
// ═══════════════════════════════════════════════════════════════

class WeeklySummary {
  final String id;
  final String userId;
  final DateTime weekStart;
  final DateTime weekEnd;
  final String summaryText;
  final Map<String, dynamic> keyMetrics;

  const WeeklySummary({
    required this.id,
    required this.userId,
    required this.weekStart,
    required this.weekEnd,
    required this.summaryText,
    required this.keyMetrics,
  });

  factory WeeklySummary.fromMap(Map<String, dynamic> map) => WeeklySummary(
    id: map['id'],
    userId: map['user_id'],
    weekStart: DateTime.parse(map['week_start']),
    weekEnd: DateTime.parse(map['week_end']),
    summaryText: map['summary_text'],
    keyMetrics: map['key_metrics'] as Map<String, dynamic>? ?? {},
  );
}