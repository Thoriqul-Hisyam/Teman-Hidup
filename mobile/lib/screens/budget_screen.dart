import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/budget_provider.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({Key? key}) : super(key: key);

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final _amountController = TextEditingController();
  final _categoryController = TextEditingController();
  final _notesController = TextEditingController();
  String _txType = 'expense'; // expense, income
  String _selectedCategory = 'Food';
  DateTime _selectedDate = DateTime.now();

  final List<String> _expenseCategories = ['Food', 'Transport', 'Rent', 'Bills', 'Entertainment', 'Salary', 'Investment'];

  @override
  void dispose() {
    _amountController.dispose();
    _categoryController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _showAddTransactionSheet() {
    _amountController.clear();
    _notesController.clear();
    _txType = 'expense';
    _selectedCategory = 'Food';
    _selectedDate = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Log Transaction',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    
                    // Transaction Type toggle
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('EXPENSE', textAlign: TextAlign.center),
                            selected: _txType == 'expense',
                            selectedColor: Colors.redAccent.withOpacity(0.2),
                            onSelected: (val) {
                              if (val) setSheetState(() => _txType = 'expense');
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('INCOME', textAlign: TextAlign.center),
                            selected: _txType == 'income',
                            selectedColor: Color(0xFF10B981).withOpacity(0.2),
                            onSelected: (val) {
                              if (val) setSheetState(() => _txType = 'income');
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Amount (Rp)',
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Category dropdown
                    Row(
                      children: [
                        const Text('Category: ', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 12),
                        DropdownButton<String>(
                          value: _selectedCategory,
                          items: _expenseCategories.map((c) {
                            return DropdownMenuItem(value: c, child: Text(c));
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setSheetState(() => _selectedCategory = val);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: _notesController,
                      decoration: const InputDecoration(
                        labelText: 'Notes / Remarks',
                        prefixIcon: Icon(Icons.edit_note),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Date Picker row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Date: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                            );
                            if (date != null) {
                              setSheetState(() => _selectedDate = date);
                            }
                          },
                          icon: const Icon(Icons.date_range),
                          label: const Text('Select Date'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    ElevatedButton(
                      onPressed: () {
                        final amt = double.tryParse(_amountController.text.trim());
                        if (amt == null || amt <= 0) return;
                        
                        Provider.of<BudgetProvider>(context, listen: false).addTransaction(
                          _txType,
                          amt,
                          _selectedCategory,
                          _notesController.text.trim(),
                          _selectedDate,
                        );
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Record Transaction', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final budget = Provider.of<BudgetProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget Tracker', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => budget.fetchTransactions(),
          ),
        ],
      ),
      body: budget.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => budget.fetchTransactions(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Financial Aggregate Overview Cards
                    Row(
                      children: [
                        Expanded(
                          child: _buildSummaryCard(
                            title: 'Income',
                            amount: budget.totalIncome,
                            color: Color(0xFF10B981),
                            icon: Icons.arrow_upward,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildSummaryCard(
                            title: 'Expenses',
                            amount: budget.totalExpense,
                            color: Colors.redAccent,
                            icon: Icons.arrow_downward,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    
                    // Balance card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: budget.netBalance >= 0 
                          ? Color(0xFF10B981).withOpacity(0.08) 
                          : Colors.redAccent.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: budget.netBalance >= 0 
                            ? Color(0xFF10B981).withOpacity(0.2) 
                            : Colors.redAccent.withOpacity(0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Net Balance', style: TextStyle(color: Colors.grey, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(
                            'Rp ${NumberFormat('#,###').format(budget.netBalance)}',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: budget.netBalance >= 0 ? Color(0xFF10B981) : Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Expense breakdown bar charts representation
                    if (budget.categoryBreakdown.isNotEmpty) ...[
                      const Text('Expense Distribution', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      ...budget.categoryBreakdown.entries.map((entry) {
                        double percentage = budget.totalExpense == 0 ? 0 : entry.value / budget.totalExpense;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(entry.key, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                                  Text(
                                    'Rp ${NumberFormat('#,###').format(entry.value)} (${(percentage * 100).toStringAsFixed(0)}%)',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: percentage,
                                  minHeight: 6,
                                  backgroundColor: Colors.grey.withOpacity(0.12),
                                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      const SizedBox(height: 24),
                    ],

                    // Transaction History Ledger
                    const Text('Transaction History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    budget.transactions.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text('No transactions recorded yet.', style: TextStyle(color: Colors.grey)),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: budget.transactions.length,
                            itemBuilder: (context, index) {
                              final tx = budget.transactions[index];
                              final isExpense = tx.type == 'expense';

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: isExpense 
                                      ? Colors.redAccent.withOpacity(0.12) 
                                      : Color(0xFF10B981).withOpacity(0.12),
                                    child: Icon(
                                      isExpense ? Icons.arrow_downward : Icons.arrow_upward,
                                      color: isExpense ? Colors.redAccent : Color(0xFF10B981),
                                    ),
                                  ),
                                  title: Text(tx.category, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Text(
                                    tx.notes.isNotEmpty ? tx.notes : DateFormat('yyyy-MM-dd').format(tx.date),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${isExpense ? "-" : "+"}Rp ${NumberFormat('#,###').format(tx.amount)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: isExpense ? Colors.redAccent : Color(0xFF10B981),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 18),
                                        onPressed: () => budget.deleteTransaction(tx.id),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: 88),
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTransactionSheet,
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: const _OffsetFabLocation(),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required double amount,
    required Color color,
    required IconData icon,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 16),
                const SizedBox(width: 4),
                Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Rp ${NumberFormat('#,###').format(amount)}',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _OffsetFabLocation extends FloatingActionButtonLocation {
  const _OffsetFabLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final double fabX = scaffoldGeometry.scaffoldSize.width - 
        scaffoldGeometry.minInsets.right - 
        scaffoldGeometry.floatingActionButtonSize.width - 16;
    final double fabY = scaffoldGeometry.scaffoldSize.height - 
        scaffoldGeometry.minInsets.bottom - 
        scaffoldGeometry.floatingActionButtonSize.height - 96;
    return Offset(fabX, fabY);
  }
}
