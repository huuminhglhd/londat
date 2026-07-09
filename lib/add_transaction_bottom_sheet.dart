import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:my_first_app/transaction.dart';
import 'package:my_first_app/category_model.dart';
import 'package:my_first_app/wallet.dart';

class AddTransactionBottomSheet extends StatefulWidget {
  final String walletId;
  final Transaction? transaction;
  final List<Wallet>? wallets;
  final String? initialType;
  const AddTransactionBottomSheet({
    super.key,
    required this.walletId,
    this.transaction,
    this.wallets,
    this.initialType,
  });

  @override
  State<AddTransactionBottomSheet> createState() =>
      _AddTransactionBottomSheetState();
}

class _AddTransactionBottomSheetState extends State<AddTransactionBottomSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  String _selectedTxType = 'expense'; // 'expense', 'income', 'loan'
  String _selectedCategory = 'Ăn uống';
  DateTime _selectedDate = DateTime.now();

  String? _destinationWalletId;

  late Box _catBox;
  List<String> _categories = [];
  List<String> _expenseCategories = [];
  List<String> _incomeCategories = [];
  List<String> _loanCategories = [];
  late List<Wallet> _wallets;
  late String _selectedWalletId;

  @override
  void initState() {
    super.initState();
    _catBox = Hive.box('categories_box');

    var rawData = _catBox.get('category_models');
    List<CategoryModel> allCats = [];
    if (rawData != null) {
      allCats = (rawData as List)
          .map((e) => CategoryModel.fromMap(e as Map))
          .toList();
    } else {
      allCats = [
        CategoryModel(id: 'inc_1', name: 'Lương', type: 'income'),
        CategoryModel(id: 'inc_2', name: 'Kinh doanh', type: 'income'),
        CategoryModel(id: 'exp_1', name: 'Ăn uống', type: 'expense'),
        CategoryModel(id: 'exp_2', name: 'Di chuyển', type: 'expense'),
        CategoryModel(id: 'loan_1', name: 'Đi vay', type: 'loan'),
        CategoryModel(id: 'loan_2', name: 'Cho vay', type: 'loan'),
      ];
    }

    _expenseCategories = allCats
        .where((c) => c.type == 'expense')
        .map((c) => c.name)
        .toList();
    _incomeCategories = allCats
        .where((c) => c.type == 'income')
        .map((c) => c.name)
        .toList();
    _loanCategories = allCats
        .where((c) => c.type == 'loan')
        .map((c) => c.name)
        .toList();

    // Tải danh sách ví
    final walletBox = Hive.box('wallets_box');
    _wallets =
        widget.wallets ??
        walletBox.values.map((w) => Wallet.fromMap(w as Map)).toList();
    _selectedWalletId = widget.transaction?.walletId ?? widget.walletId;
    if (_wallets.isNotEmpty &&
        !_wallets.any((w) => w.id == _selectedWalletId)) {
      _selectedWalletId = _wallets.first.id;
    }

    if (_wallets.isNotEmpty) {
      final otherWallets = _wallets
          .where((w) => w.id != _selectedWalletId)
          .toList();
      if (otherWallets.isNotEmpty) {
        _destinationWalletId = otherWallets.first.id;
      } else {
        _destinationWalletId = null;
      }
    }

    // Nếu đang chỉnh sửa thì điền sẵn dữ liệu giao dịch cũ
    if (widget.transaction != null) {
      final tx = widget.transaction!;
      _titleController.text = tx.title;
      bool isRoundNumber = tx.amount == tx.amount.toInt();
      _amountController.text = isRoundNumber
          ? tx.amount.toInt().toString()
          : tx.amount.toString();

      // Determine type based on category existence
      if (_incomeCategories.contains(tx.category)) {
        _selectedTxType = 'income';
      } else if (_loanCategories.contains(tx.category)) {
        _selectedTxType = 'loan';
      } else {
        _selectedTxType = 'expense';
      }

      _selectedDate = tx.date;
      _updateCategoryList();
      if (!_categories.contains(tx.category)) {
        _categories.add(tx.category); // Đảm bảo danh mục tồn tại trong dropdown
      }
      _selectedCategory = tx.category;
    } else {
      _selectedTxType = widget.initialType ?? 'expense';
      _updateCategoryList();
      _selectedCategory = _categories.isNotEmpty ? _categories.first : '';
    }
  }

  void _updateCategoryList() {
    if (_selectedTxType == 'expense') _categories = _expenseCategories;
    if (_selectedTxType == 'income') _categories = _incomeCategories;
    if (_selectedTxType == 'loan') _categories = _loanCategories;
    if (_selectedTxType == 'transfer') _categories = ['Chuyển tiền'];
  }

  void _onTypeChanged(String type) {
    setState(() {
      _selectedTxType = type;
      _updateCategoryList();
      if (!_categories.contains(_selectedCategory)) {
        _selectedCategory = _categories.isNotEmpty ? _categories.first : '';
      }
    });
  }

  List<Wallet> get _destinationWallets {
    return _wallets.where((w) => w.id != _selectedWalletId).toList();
  }

  void _onSourceWalletChanged(String newWalletId) {
    setState(() {
      _selectedWalletId = newWalletId;
      final dests = _destinationWallets;
      if (dests.isEmpty) {
        _destinationWalletId = null;
      } else if (!dests.any((w) => w.id == _destinationWalletId)) {
        _destinationWalletId = dests.first.id;
      }
    });
  }

  void _submit() {
    final title = _titleController.text.trim();
    final amount = double.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) return;

    final String deviceName = widget.transaction?.deviceName ??
        (Hive.box('settings_box').get('device_user_name', defaultValue: 'Chưa rõ') as String);

    if (_selectedTxType == 'transfer') {
      if (_destinationWalletId == null) return;
      final tx1 = Transaction(
        id:
            widget.transaction?.id ??
            '${DateTime.now().millisecondsSinceEpoch}_1',
        title: title.isNotEmpty ? title : 'Chuyển tiền',
        amount: amount,
        date: _selectedDate,
        isIncome: false,
        category: 'Chuyển tiền',
        walletId: _selectedWalletId,
        deviceName: deviceName,
      );
      final tx2 = Transaction(
        id: widget.transaction?.id != null
            ? '${widget.transaction!.id}_2'
            : '${DateTime.now().millisecondsSinceEpoch}_2',
        title: title.isNotEmpty ? title : 'Chuyển tiền',
        amount: amount,
        date: _selectedDate,
        isIncome: true,
        category: 'Chuyển tiền',
        walletId: _destinationWalletId!,
        deviceName: deviceName,
      );
      Navigator.of(context).pop([tx1, tx2]);
      return;
    }

    Navigator.of(context).pop(
      Transaction(
        id:
            widget.transaction?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        amount: amount,
        date: _selectedDate,
        isIncome: _selectedTxType == 'income' || _selectedTxType == 'loan',
        category: _selectedCategory,
        walletId: _selectedWalletId,
        deviceName: deviceName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        top: 24,
        left: 24,
        right: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.transaction == null
                ? 'Ghi chép giao dịch'
                : 'Chỉnh sửa giao dịch',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Chi tiêu'),
                  selected: _selectedTxType == 'expense',
                  selectedColor: Colors.red.shade100,
                  onSelected: (_) => _onTypeChanged('expense'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Thu nhập'),
                  selected: _selectedTxType == 'income',
                  selectedColor: Colors.green.shade100,
                  onSelected: (_) => _onTypeChanged('income'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Vay/Nợ'),
                  selected: _selectedTxType == 'loan',
                  selectedColor: Colors.blue.shade100,
                  onSelected: (_) => _onTypeChanged('loan'),
                ),
                if (widget.transaction == null && _wallets.length > 1) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Chuyển tiền'),
                    selected: _selectedTxType == 'transfer',
                    selectedColor: Colors.purple.shade100,
                    onSelected: (_) => _onTypeChanged('transfer'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Số tiền (₫)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Ghi chú chi tiết',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          // Chọn ví/tài khoản
          if (_selectedTxType == 'transfer') ...[
            DropdownButtonFormField<String>(
              initialValue: _selectedWalletId,
              items: _wallets
                  .map(
                    (w) => DropdownMenuItem(value: w.id, child: Text(w.name)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) _onSourceWalletChanged(v);
              },
              decoration: const InputDecoration(
                labelText: 'Từ ví (Ví gửi)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _destinationWalletId,
              items: _destinationWallets
                  .map(
                    (w) => DropdownMenuItem(value: w.id, child: Text(w.name)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _destinationWalletId = v);
              },
              decoration: const InputDecoration(
                labelText: 'Đến ví (Ví nhận)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ] else ...[
            DropdownButtonFormField<String>(
              initialValue: _selectedWalletId,
              items: _wallets
                  .map(
                    (w) => DropdownMenuItem(value: w.id, child: Text(w.name)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedWalletId = v);
              },
              decoration: const InputDecoration(
                labelText: 'Chọn ví/tài khoản',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _categories.contains(_selectedCategory)
                      ? _selectedCategory
                      : null,
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedCategory = v);
                  },
                  decoration: const InputDecoration(
                    labelText: 'Hạng mục',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate.isAfter(DateTime.now())
                          ? DateTime.now()
                          : _selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) setState(() => _selectedDate = date);
                  },
                  icon: const Icon(Icons.calendar_month),
                  label: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal.shade700,
                foregroundColor: Colors.white,
              ),
              child: const Text('Lưu giao dịch'),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
