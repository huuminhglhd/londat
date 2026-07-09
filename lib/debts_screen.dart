import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:my_first_app/debt_model.dart';

class DebtsScreen extends StatefulWidget {
  const DebtsScreen({super.key});

  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  String _filterStatus = 'unpaid'; // 'all', 'unpaid', 'paid'
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Sổ nợ'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ValueListenableBuilder(
        valueListenable: Hive.box('debts_box').listenable(),
        builder: (context, Box box, _) {
          final List<Debt> allDebts = box.values
              .map((val) => Debt.fromMap(val as Map))
              .toList();

          // Tính toán tổng số tiền
          double totalLending = 0; // Mình cho vay (phải thu)
          double totalBorrowing = 0; // Mình đi vay (phải trả)

          for (var debt in allDebts) {
            if (!debt.isPaid) {
              if (debt.type == 'lending') {
                totalLending += debt.amount;
              } else {
                totalBorrowing += debt.amount;
              }
            }
          }

          // Lọc danh sách nợ theo bộ lọc
          List<Debt> filteredDebts = allDebts;
          if (_filterStatus == 'unpaid') {
            filteredDebts = allDebts.where((d) => !d.isPaid).toList();
          } else if (_filterStatus == 'paid') {
            filteredDebts = allDebts.where((d) => d.isPaid).toList();
          }

          // Sắp xếp: Mới nhất lên đầu
          filteredDebts.sort((a, b) => b.date.compareTo(a.date));

          return Column(
            children: [
              // Thẻ thống kê số tiền ở trên cùng
              _buildStatsHeader(totalLending, totalBorrowing),

              // Bộ lọc trạng thái thanh toán
              _buildFilterSection(),

              // Danh sách khoản nợ
              Expanded(
                child: filteredDebts.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filteredDebts.length,
                        itemBuilder: (context, index) {
                          final debt = filteredDebts[index];
                          return _buildDebtCard(debt, box);
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDebtBottomSheet(context),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  // Tiêu đề thống kê
  Widget _buildStatsHeader(double totalLending, double totalBorrowing) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.teal.shade700,
      child: Row(
        children: [
          // Thống kê Cho vay
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cho vay (Cần thu)',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _currencyFormat.format(totalLending),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Thống kê Đi vay
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Đi vay (Cần trả)',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _currencyFormat.format(totalBorrowing),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Bộ lọc
  Widget _buildFilterSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildFilterChip('unpaid', 'Chưa trả'),
          const SizedBox(width: 10),
          _buildFilterChip('paid', 'Đã trả'),
          const SizedBox(width: 10),
          _buildFilterChip('all', 'Tất cả'),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String status, String label) {
    final isSelected = _filterStatus == status;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: Colors.teal.shade700,
      textColor: isSelected ? Colors.white : Colors.black87,
      onSelected: (val) {
        if (val) {
          setState(() {
            _filterStatus = status;
          });
        }
      },
    );
  }

  // Giao diện trống khi không có nợ
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.menu_book_rounded,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            _filterStatus == 'unpaid'
                ? 'Không có khoản nợ nào chưa thanh toán!'
                : _filterStatus == 'paid'
                    ? 'Chưa có khoản nợ nào được thanh toán.'
                    : 'Sổ nợ của bạn đang trống.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
        ],
      ),
    );
  }

  // Thẻ hiển thị khoản nợ
  Widget _buildDebtCard(Debt debt, Box box) {
    final isLending = debt.type == 'lending';
    final accentColor = isLending ? Colors.teal.shade700 : Colors.red.shade700;
    final dateStr = DateFormat('dd/MM/yyyy').format(debt.date);
    final dueDateStr = debt.dueDate != null
        ? DateFormat('dd/MM/yyyy').format(debt.dueDate!)
        : 'Không có';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: debt.isPaid
              ? Colors.grey.shade300
              : accentColor.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showAddEditDebtBottomSheet(context, debt: debt),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Icon biểu thị loại nợ
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: debt.isPaid
                      ? Colors.grey.shade100
                      : accentColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  debt.isPaid
                      ? Icons.done_all_rounded
                      : (isLending ? Icons.arrow_upward : Icons.arrow_downward),
                  color: debt.isPaid ? Colors.grey : accentColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              // Thông tin khoản nợ
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          debt.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            decoration:
                                debt.isPaid ? TextDecoration.lineThrough : null,
                            color: debt.isPaid ? Colors.grey : Colors.black87,
                          ),
                        ),
                        Text(
                          isLending
                              ? '+${_currencyFormat.format(debt.amount)}'
                              : '-${_currencyFormat.format(debt.amount)}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: debt.isPaid ? Colors.grey : accentColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Ngày vay: $dateStr',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                        if (!debt.isPaid)
                          Text(
                            'Hạn trả: $dueDateStr',
                            style: TextStyle(
                              color: debt.dueDate != null &&
                                      debt.dueDate!.isBefore(DateTime.now())
                                  ? Colors.red.shade700
                                  : Colors.grey.shade600,
                              fontSize: 12,
                              fontWeight: debt.dueDate != null &&
                                      debt.dueDate!.isBefore(DateTime.now())
                                  ? FontWeight.w600
                                  : null,
                            ),
                          ),
                      ],
                    ),
                    if (debt.notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Ghi chú: ${debt.notes}',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Menu hành động nhanh
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.grey),
                onSelected: (value) async {
                  if (value == 'togglePaid') {
                    final updated = Debt(
                      id: debt.id,
                      name: debt.name,
                      amount: debt.amount,
                      type: debt.type,
                      date: debt.date,
                      dueDate: debt.dueDate,
                      isPaid: !debt.isPaid,
                      notes: debt.notes,
                    );
                    await box.put(debt.id, updated.toMap());
                  } else if (value == 'delete') {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Xác nhận xóa?'),
                        content: const Text('Bạn có chắc chắn muốn xóa khoản nợ này không?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text('Hủy'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await box.delete(debt.id);
                    }
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'togglePaid',
                    child: Text(debt.isPaid ? 'Đánh dấu chưa trả' : 'Đánh dấu đã trả'),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Xóa khoản nợ', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Thêm / sửa khoản nợ
  void _showAddEditDebtBottomSheet(BuildContext context, {Debt? debt}) {
    final bool isEdit = debt != null;
    final formKey = GlobalKey<FormState>();
    
    final nameController = TextEditingController(text: debt?.name ?? '');
    final amountController = TextEditingController(
      text: debt != null ? debt.amount.toStringAsFixed(0) : '',
    );
    final notesController = TextEditingController(text: debt?.notes ?? '');
    
    String debtType = debt?.type ?? 'lending'; // 'lending' or 'borrowing'
    DateTime selectedDate = debt?.date ?? DateTime.now();
    DateTime? selectedDueDate = debt?.dueDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isEdit ? 'Sửa khoản nợ' : 'Thêm khoản nợ mới',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      // Chọn phân loại nợ
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => setSheetState(() => debtType = 'lending'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: debtType == 'lending'
                                      ? Colors.teal.shade50
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: debtType == 'lending'
                                        ? Colors.teal.shade700
                                        : Colors.transparent,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.arrow_upward,
                                      color: debtType == 'lending'
                                          ? Colors.teal.shade700
                                          : Colors.grey,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Cho vay (Phải thu)',
                                      style: TextStyle(
                                        color: debtType == 'lending'
                                            ? Colors.teal.shade700
                                            : Colors.grey.shade700,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InkWell(
                              onTap: () => setSheetState(() => debtType = 'borrowing'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: debtType == 'borrowing'
                                      ? Colors.red.shade50
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: debtType == 'borrowing'
                                        ? Colors.red.shade700
                                        : Colors.transparent,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.arrow_downward,
                                      color: debtType == 'borrowing'
                                          ? Colors.red.shade700
                                          : Colors.grey,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Đi vay (Phải trả)',
                                      style: TextStyle(
                                        color: debtType == 'borrowing'
                                            ? Colors.red.shade700
                                            : Colors.grey.shade700,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Tên đối tác
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Tên đối tác (Người vay/cho vay)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Vui lòng nhập tên đối tác';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      // Số tiền
                      TextFormField(
                        controller: amountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Số tiền nợ (đ)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.monetization_on),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Vui lòng nhập số tiền';
                          }
                          if (double.tryParse(value) == null ||
                              double.parse(value) <= 0) {
                            return 'Số tiền phải là số lớn hơn 0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      // Chọn ngày vay
                      ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                          side: BorderSide(color: Colors.grey.shade400),
                        ),
                        title: Text(
                          'Ngày vay: ${DateFormat('dd/MM/yyyy').format(selectedDate)}',
                        ),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (date != null) {
                            setSheetState(() => selectedDate = date);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      // Chọn ngày hạn trả
                      ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                          side: BorderSide(color: Colors.grey.shade400),
                        ),
                        title: Text(
                          selectedDueDate == null
                              ? 'Hạn trả: Chưa thiết lập (Không bắt buộc)'
                              : 'Hạn trả: ${DateFormat('dd/MM/yyyy').format(selectedDueDate!)}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (selectedDueDate != null)
                              IconButton(
                                icon: const Icon(Icons.clear, color: Colors.grey),
                                onPressed: () {
                                  setSheetState(() => selectedDueDate = null);
                                },
                              ),
                            const Icon(Icons.calendar_month),
                          ],
                        ),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: selectedDueDate ?? DateTime.now().add(const Duration(days: 30)),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (date != null) {
                            setSheetState(() => selectedDueDate = date);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      // Ghi chú
                      TextFormField(
                        controller: notesController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Ghi chú thêm',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.note),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Nút lưu
                      ElevatedButton(
                        onPressed: () async {
                          if (formKey.currentState!.validate()) {
                            final box = Hive.box('debts_box');
                            final id = debt?.id ?? 'debt_${DateTime.now().millisecondsSinceEpoch}';
                            final isPaid = debt?.isPaid ?? false;

                            final newDebt = Debt(
                              id: id,
                              name: nameController.text.trim(),
                              amount: double.parse(amountController.text.trim()),
                              type: debtType,
                              date: selectedDate,
                              dueDate: selectedDueDate,
                              isPaid: isPaid,
                              notes: notesController.text.trim(),
                            );

                            await box.put(id, newDebt.toMap());
                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isEdit
                                        ? 'Cập nhật khoản nợ thành công!'
                                        : 'Thêm khoản nợ mới thành công!',
                                  ),
                                  backgroundColor: Colors.teal.shade700,
                                ),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          isEdit ? 'LƯU THAY ĐỔI' : 'THÊM KHOẢN NỢ',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// Widget ChoiceChip mở rộng để hỗ trợ màu chữ động
class ChoiceChip extends StatelessWidget {
  final Widget label;
  final bool selected;
  final Color selectedColor;
  final Color textColor;
  final ValueChanged<bool> onSelected;

  const ChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.textColor,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onSelected(!selected),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? selectedColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? selectedColor : Colors.grey.shade300,
            width: 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: selectedColor.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: DefaultTextStyle(
          style: TextStyle(
            color: textColor,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
          child: label,
        ),
      ),
    );
  }
}
