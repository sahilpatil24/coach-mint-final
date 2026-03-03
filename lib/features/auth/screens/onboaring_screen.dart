import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _saving = false;

  // Step 1 — income type
  String _incomeType = 'gig';

  // Step 2 — wallet balance
  final _balanceController = TextEditingController();

  // Step 3 — next income
  final _incomeDateController = TextEditingController();
  final _incomeAmountController = TextEditingController();
  DateTime? _nextIncomeDate;

  // Step 4 — first bill (optional)
  final _billNameController = TextEditingController();
  final _billAmountController = TextEditingController();
  final _billDateController = TextEditingController();
  DateTime? _billDate;

  final List<String> _incomeTypes = ['gig', 'student', 'salaried', 'freelancer'];
  final List<String> _incomeLabels = ['Gig Worker', 'Student', 'Salaried', 'Freelancer'];
  final List<IconData> _incomeIcons = [
    Icons.delivery_dining,
    Icons.school,
    Icons.business_center,
    Icons.computer,
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _balanceController.dispose();
    _incomeDateController.dispose();
    _incomeAmountController.dispose();
    _billNameController.dispose();
    _billAmountController.dispose();
    _billDateController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < 3) {
      _pageController.nextPage(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut);
      setState(() => _currentPage++);
    } else {
      _save();
    }
  }

  void _back() {
    if (_currentPage > 0) {
      _pageController.previousPage(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut);
      setState(() => _currentPage--);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;

      // Update user income type
      await Supabase.instance.client
          .from('users')
          .update({'income_type': _incomeType}).eq('id', userId);

      // Create profile
      final balance = double.tryParse(_balanceController.text) ?? 0;
      final expectedIncome =
      double.tryParse(_incomeAmountController.text);

      await Supabase.instance.client.from('user_profile').upsert({
        'user_id': userId,
        'starting_balance': balance,
        'current_wallet': balance,
        'next_income_date':
        _nextIncomeDate?.toIso8601String().split('T')[0],
        'expected_income': expectedIncome,
        'income_source_label': _incomeLabels[_incomeTypes.indexOf(_incomeType)],
        'onboarding_complete': true,
      });

      // Add first bill if entered
      final billName = _billNameController.text.trim();
      final billAmount = double.tryParse(_billAmountController.text);
      if (billName.isNotEmpty && billAmount != null && _billDate != null) {
        await Supabase.instance.client.from('bills').insert({
          'user_id': userId,
          'name': billName,
          'amount': billAmount,
          'due_date': _billDate!.toIso8601String().split('T')[0],
          'is_recurring': false,
        });
      }

      if (mounted) context.go('/dashboard');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving: $e'),
          backgroundColor: AppTheme.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                children: List.generate(4, (i) {
                  return Expanded(
                    child: Container(
                      height: 3,
                      margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                      decoration: BoxDecoration(
                        color: i <= _currentPage
                            ? AppTheme.brand
                            : AppTheme.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),

            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _Step1IncomeType(
                    selected: _incomeType,
                    types: _incomeTypes,
                    labels: _incomeLabels,
                    icons: _incomeIcons,
                    onSelect: (v) => setState(() => _incomeType = v),
                  ),
                  _Step2Balance(controller: _balanceController),
                  _Step3Income(
                    amountController: _incomeAmountController,
                    dateController: _incomeDateController,
                    selectedDate: _nextIncomeDate,
                    onDatePicked: (d) {
                      setState(() {
                        _nextIncomeDate = d;
                        _incomeDateController.text =
                        '${d.day}/${d.month}/${d.year}';
                      });
                    },
                  ),
                  _Step4Bill(
                    nameController: _billNameController,
                    amountController: _billAmountController,
                    dateController: _billDateController,
                    selectedDate: _billDate,
                    onDatePicked: (d) {
                      setState(() {
                        _billDate = d;
                        _billDateController.text =
                        '${d.day}/${d.month}/${d.year}';
                      });
                    },
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  if (_currentPage > 0)
                    Expanded(
                      child: CMButton(
                        label: 'Back',
                        onPressed: _back,
                        outline: true,
                      ),
                    ),
                  if (_currentPage > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: CMButton(
                      label: _currentPage == 3 ? 'Get Started' : 'Continue',
                      onPressed: _next,
                      loading: _saving,
                      icon: _currentPage == 3
                          ? Icons.rocket_launch_rounded
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Step 1: Income Type ────────────────────────────────────────────────────

class _Step1IncomeType extends StatelessWidget {
  final String selected;
  final List<String> types;
  final List<String> labels;
  final List<IconData> icons;
  final ValueChanged<String> onSelect;

  const _Step1IncomeType({
    required this.selected,
    required this.types,
    required this.labels,
    required this.icons,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text('How do you earn?',
              style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 8),
          Text(
            'This helps us personalise your financial advice.',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 32),
          ...List.generate(types.length, (i) {
            final isSelected = selected == types[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () => onSelect(types[i]),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.brand.withOpacity(0.1)
                        : AppTheme.surfaceCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color:
                      isSelected ? AppTheme.brand : AppTheme.border,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.brand.withOpacity(0.2)
                              : AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icons[i],
                            color: isSelected
                                ? AppTheme.brand
                                : AppTheme.textMuted,
                            size: 22),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? AppTheme.brand
                              : AppTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      if (isSelected)
                        const Icon(Icons.check_circle_rounded,
                            color: AppTheme.brand, size: 20),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── Step 2: Balance ─────────────────────────────────────────────────────────

class _Step2Balance extends StatelessWidget {
  final TextEditingController controller;
  const _Step2Balance({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text('Your wallet right now',
              style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 8),
          Text(
            'Roughly how much is in your account today?\nThis stays on your phone — SMS updates it automatically.',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: AppTheme.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                const Text('₹',
                    style: TextStyle(
                        fontSize: 32,
                        color: AppTheme.brand,
                        fontWeight: FontWeight.w800)),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}'))
                    ],
                    style: const TextStyle(
                        fontSize: 32, fontWeight: FontWeight.w700),
                    decoration: const InputDecoration(
                      hintText: '0',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                    autofocus: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const CMCard(
            child: Row(
              children: [
                Icon(Icons.lock_outline, size: 16, color: AppTheme.brand),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'This is your starting point only. Your SMS keeps it updated automatically.',
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Step 3: Next Income ──────────────────────────────────────────────────────

class _Step3Income extends StatelessWidget {
  final TextEditingController amountController;
  final TextEditingController dateController;
  final DateTime? selectedDate;
  final ValueChanged<DateTime> onDatePicked;

  const _Step3Income({
    required this.amountController,
    required this.dateController,
    required this.selectedDate,
    required this.onDatePicked,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text('Next income', style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 8),
          Text(
            'When do you expect to get paid next?',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 32),
          TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Expected amount (₹)',
              prefixText: '₹ ',
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate:
                DateTime.now().add(const Duration(days: 7)),
                firstDate: DateTime.now(),
                lastDate:
                DateTime.now().add(const Duration(days: 60)),
                builder: (ctx, child) => Theme(
                  data: Theme.of(ctx).copyWith(
                    colorScheme: const ColorScheme.dark(
                        primary: AppTheme.brand,
                        surface: AppTheme.surfaceCard),
                  ),
                  child: child!,
                ),
              );
              if (d != null) onDatePicked(d);
            },
            child: AbsorbPointer(
              child: TextField(
                controller: dateController,
                decoration: const InputDecoration(
                  labelText: 'Date of next payment',
                  suffixIcon: Icon(Icons.calendar_today_rounded,
                      color: AppTheme.brand),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Step 4: First Bill ───────────────────────────────────────────────────────

class _Step4Bill extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController amountController;
  final TextEditingController dateController;
  final DateTime? selectedDate;
  final ValueChanged<DateTime> onDatePicked;

  const _Step4Bill({
    required this.nameController,
    required this.amountController,
    required this.dateController,
    required this.selectedDate,
    required this.onDatePicked,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text('Any upcoming bills?',
              style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 8),
          Text(
            'Add one to start — you can add more anytime.\nSkip if you have none right now.',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: AppTheme.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 32),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(labelText: 'Bill name (e.g. Jio Recharge)'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: 'Amount (₹)', prefixText: '₹ '),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate:
                DateTime.now().add(const Duration(days: 7)),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 90)),
                builder: (ctx, child) => Theme(
                  data: Theme.of(ctx).copyWith(
                    colorScheme: const ColorScheme.dark(
                        primary: AppTheme.brand,
                        surface: AppTheme.surfaceCard),
                  ),
                  child: child!,
                ),
              );
              if (d != null) onDatePicked(d);
            },
            child: AbsorbPointer(
              child: TextField(
                controller: dateController,
                decoration: const InputDecoration(
                  labelText: 'Due date',
                  suffixIcon: Icon(Icons.calendar_today_rounded,
                      color: AppTheme.brand),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}