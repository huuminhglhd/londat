import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:my_first_app/wallet.dart';

class AddEditWalletBottomSheet extends StatefulWidget {
  final Wallet? existingWallet;
  const AddEditWalletBottomSheet({super.key, this.existingWallet});

  @override
  State<AddEditWalletBottomSheet> createState() =>
      _AddEditWalletBottomSheetState();
}

class _AddEditWalletBottomSheetState extends State<AddEditWalletBottomSheet> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _bankAccountController = TextEditingController();

  String _selectedType = 'basic';
  bool _excludeFromReport = false;
  bool _isPrivate = false;

  final Map<String, String> _walletTypes = {
    'basic': 'Ví cơ bản (Basic)',
    'atm': 'Ví liên kết (ATM)',
    'credit': 'Ví tín dụng (Credit Card)',
    'savings': 'Ví tiết kiệm (Savings)',
  };

  @override
  void initState() {
    super.initState();
    // Nếu đang Edit thì tự động điền sẵn dữ liệu cũ vào Form
    if (widget.existingWallet != null) {
      _nameController.text = widget.existingWallet!.name;

      // Nếu số là số tròn (VD: 50000.0) thì bỏ phần thập phân (.0) đi cho đẹp UI
      bool isRoundNumber =
          widget.existingWallet!.initialAmount ==
          widget.existingWallet!.initialAmount.toInt();
      _amountController.text = isRoundNumber
          ? widget.existingWallet!.initialAmount.toInt().toString()
          : widget.existingWallet!.initialAmount.toString();

      _selectedType = widget.existingWallet!.type;
      _excludeFromReport = widget.existingWallet!.excludeFromReport;
      _isPrivate = widget.existingWallet!.isPrivate;
      _bankAccountController.text = widget.existingWallet!.bankAccountNumber;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _bankAccountController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text;
    final amount = double.tryParse(_amountController.text) ?? 0;
    if (name.isEmpty) return;

    Navigator.of(context).pop(
      Wallet(
        id:
            widget.existingWallet?.id ??
            'wallet_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        initialAmount: amount,
        iconCode:
            widget.existingWallet?.iconCode ??
            0xe041, // 0xe041 là mã của Icons.account_balance_wallet
        type: _selectedType,
        balance: widget.existingWallet != null
            ? widget.existingWallet!.balance +
                  (amount - widget.existingWallet!.initialAmount)
            : amount,
        bankProvider: widget.existingWallet?.bankProvider ?? 'none',
        bankAccountNumber: _bankAccountController.text.trim(),
        apiKey: widget.existingWallet?.apiKey ?? '',
        excludeFromReport: _excludeFromReport,
        isPrivate: _isPrivate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdminMode = Hive.box('settings_box').get('is_admin_mode', defaultValue: false) as bool;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        top: 24,
        left: 24,
        right: 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.existingWallet == null ? 'Thêm ví mới' : 'Chỉnh sửa ví',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedType,
              items: _walletTypes.entries
                  .map(
                    (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() {
                  _selectedType = val!;
                });
              },
              decoration: const InputDecoration(
                labelText: 'Loại ví',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Tên ví',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Số dư ban đầu (₫)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_selectedType == 'atm' || _selectedType == 'credit') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _bankAccountController,
                decoration: const InputDecoration(
                  labelText: 'Số tài khoản ngân hàng / Số thẻ',
                  helperText: 'Dùng làm từ khóa nhận diện chính xác giao dịch qua thông báo.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Không tính vào báo cáo'),
              subtitle: const Text(
                'Bỏ qua ví này khi tính tổng tài sản và báo cáo thu chi',
              ),
              value: _excludeFromReport,
              onChanged: (val) {
                setState(() {
                  _excludeFromReport = val;
                });
              },
              activeThumbColor: Colors.teal.shade700,
              contentPadding: EdgeInsets.zero,
            ),
            if (isAdminMode && widget.existingWallet != null)
              SwitchListTile(
                title: const Text('Ví riêng tư'),
                subtitle: const Text(
                  'Chỉ hiển thị ví này khi ở chế độ Quản trị (Máy chính)',
                ),
                value: _isPrivate,
                onChanged: (val) {
                  setState(() {
                    _isPrivate = val;
                  });
                },
                activeThumbColor: Colors.teal.shade700,
                contentPadding: EdgeInsets.zero,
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
                child: const Text('Lưu thông tin'),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
