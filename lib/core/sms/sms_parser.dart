import 'dart:convert';
import 'package:crypto/crypto.dart';

class ParsedTransaction {
  final String type;       // 'credit' | 'debit'
  final double amount;
  final double? balance;   // Available balance from SMS
  final String? merchant;
  final double confidence;
  final String smsHash;

  const ParsedTransaction({
    required this.type,
    required this.amount,
    this.balance,
    this.merchant,
    required this.confidence,
    required this.smsHash,
  });
}

class SMSParser {
  // ── Debit patterns ────────────────────────────────────────────────────────
  static final List<RegExp> _debitPatterns = [
    RegExp(
      r'(?:debited|deducted|paid|spent).{0,30}?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)',
      caseSensitive: false,
    ),
    RegExp(
      r'(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*).{0,30}?(?:debited|deducted|paid)',
      caseSensitive: false,
    ),
    RegExp(
      r'transferred.{0,20}?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)',
      caseSensitive: false,
    ),
    RegExp(
      r'UPI.{0,30}?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*).{0,20}?(?:sent|paid|debit)',
      caseSensitive: false,
    ),
    RegExp(
      r'purchase.{0,20}?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)',
      caseSensitive: false,
    ),
  ];

  // ── Credit patterns ───────────────────────────────────────────────────────
  static final List<RegExp> _creditPatterns = [
    RegExp(
      r'(?:credited|received|deposited).{0,30}?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)',
      caseSensitive: false,
    ),
    RegExp(
      r'(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*).{0,30}?(?:credited|received|deposited)',
      caseSensitive: false,
    ),
    RegExp(
      r'payment.{0,20}?received.{0,20}?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)',
      caseSensitive: false,
    ),
    RegExp(
      r'(?:salary|credit).{0,20}?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)',
      caseSensitive: false,
    ),
  ];

  // ── Available balance pattern ─────────────────────────────────────────────
  static final RegExp _balancePattern = RegExp(
    r'(?:Avl\.?\s*Bal|Available\s*Bal|Avail\.?\s*Balance|Bal\.?)\s*:?\s*(?:Rs\.?|INR|₹)?\s*([\d,]+\.?\d*)',
    caseSensitive: false,
  );

  // ── Merchant / UPI reference ──────────────────────────────────────────────
  static final RegExp _merchantPattern = RegExp(
    r'(?:to|at|from|@|UPI-)\s*([A-Za-z0-9@._\-]{3,40})',
    caseSensitive: false,
  );

  // ── Known bank sender IDs ─────────────────────────────────────────────────
  static const Set<String> knownBankSenders = {
    'HDFCBK', 'SBIINB', 'ICICIB', 'AXISBK', 'KOTAKB',
    'PAYTMB', 'PHONEPE', 'GPAY', 'YESBNK', 'INDUSB',
    'BOIIND', 'CANBNK', 'PNBSMS', 'UNIONB', 'CENTBK',
    'IDFCBK', 'SCBINB', 'RBLBNK', 'FEDBK', 'JSBBANK',
  };

  /// Main parse method. Returns null if not a valid bank transaction SMS.
  static ParsedTransaction? parse(String smsBody, String senderId) {
    // Step 1: Sender filter
    if (!knownBankSenders.contains(senderId.toUpperCase())) return null;

    // Step 2: Hash for dedup
    final hash = sha256
        .convert(utf8.encode(smsBody.trim()))
        .toString();

    // Step 3: Try debit
    for (final pattern in _debitPatterns) {
      final match = pattern.firstMatch(smsBody);
      if (match != null) {
        return ParsedTransaction(
          type: 'debit',
          amount: _parseAmount(match.group(1)!),
          balance: _extractBalance(smsBody),
          merchant: _extractMerchant(smsBody),
          confidence: 0.90,
          smsHash: hash,
        );
      }
    }

    // Step 4: Try credit
    for (final pattern in _creditPatterns) {
      final match = pattern.firstMatch(smsBody);
      if (match != null) {
        return ParsedTransaction(
          type: 'credit',
          amount: _parseAmount(match.group(1)!),
          balance: _extractBalance(smsBody),
          merchant: _extractMerchant(smsBody),
          confidence: 0.90,
          smsHash: hash,
        );
      }
    }

    return null;
  }

  static double _parseAmount(String raw) {
    return double.parse(raw.replaceAll(',', ''));
  }

  static double? _extractBalance(String sms) {
    final match = _balancePattern.firstMatch(sms);
    if (match == null) return null;
    return double.tryParse(match.group(1)!.replaceAll(',', ''));
  }

  static String? _extractMerchant(String sms) {
    final match = _merchantPattern.firstMatch(sms);
    return match?.group(1);
  }

  /// Auto-categorise a transaction by merchant keyword
  static Map<String, String> autoCategorise(String? merchant, double amount, String type) {
    if (merchant == null) {
      return {'category_top': type == 'credit' ? 'income' : 'needs', 'category_sub': 'other'};
    }

    final m = merchant.toLowerCase();

    // Income keywords
    if (type == 'credit') {
      if (_contains(m, ['swiggy', 'zomato', 'dunzo', 'blinkit', 'zepto', 'instamart'])) {
        return {'category_top': 'income', 'category_sub': 'gig_earning'};
      }
      return {'category_top': 'income', 'category_sub': 'credit'};
    }

    // Needs
    if (_contains(m, ['electricity', 'bescom', 'msedcl', 'torrent', 'tata power'])) {
      return {'category_top': 'needs', 'category_sub': 'utility'};
    }
    if (_contains(m, ['jio', 'airtel', 'vi', 'bsnl', 'vodafone'])) {
      return {'category_top': 'needs', 'category_sub': 'recharge'};
    }
    if (_contains(m, ['petrol', 'diesel', 'hp petro', 'ioc', 'bharat petroleum', 'fuel'])) {
      return {'category_top': 'needs', 'category_sub': 'fuel'};
    }
    if (_contains(m, ['apollo', 'medplus', 'netmeds', 'pharmacy', 'hospital', 'clinic'])) {
      return {'category_top': 'needs', 'category_sub': 'medical'};
    }
    if (_contains(m, ['dmart', 'reliance fresh', 'big bazaar', 'grofer', 'bigbasket'])) {
      return {'category_top': 'needs', 'category_sub': 'groceries'};
    }
    if (_contains(m, ['emi', 'loan', 'hdfc loan', 'bajaj', 'nbfc'])) {
      return {'category_top': 'needs', 'category_sub': 'emi'};
    }

    // Wants
    if (_contains(m, ['swiggy', 'zomato', 'dominos', 'mcdonalds', 'kfc', 'pizza'])) {
      return {'category_top': 'wants', 'category_sub': 'food_delivery'};
    }
    if (_contains(m, ['amazon', 'flipkart', 'myntra', 'meesho', 'ajio', 'nykaa'])) {
      return {'category_top': 'wants', 'category_sub': 'shopping'};
    }
    if (_contains(m, ['netflix', 'hotstar', 'prime', 'youtube', 'spotify', 'gaana'])) {
      return {'category_top': 'wants', 'category_sub': 'entertainment'};
    }

    // Savings
    if (_contains(m, ['mutual fund', 'sip', 'zerodha', 'groww', 'fd', 'ppf'])) {
      return {'category_top': 'savings', 'category_sub': 'investment'};
    }

    return {'category_top': 'wants', 'category_sub': 'other'};
  }

  static bool _contains(String text, List<String> keywords) {
    return keywords.any((k) => text.contains(k));
  }
}