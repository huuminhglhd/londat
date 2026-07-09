import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:my_first_app/transaction.dart';
import 'package:my_first_app/wallet.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:my_first_app/add_transaction_bottom_sheet.dart';

class TransactionDetailScreen extends StatefulWidget {
  final Transaction transaction;
  final Wallet wallet;
  final int categoryIconCode;
  final ValueChanged<String> onDelete;
  final ValueChanged<Transaction> onEdit;

  const TransactionDetailScreen({
    super.key,
    required this.transaction,
    required this.wallet,
    required this.categoryIconCode,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late Transaction _tx;

  @override
  void initState() {
    super.initState();
    _tx = widget.transaction;
  }

  String _getWalletName(String walletId) {
    try {
      final box = Hive.box('wallets_box');
      final map = box.get(walletId);
      if (map != null) {
        return Wallet.fromMap(map as Map).name;
      }
    } catch (_) {}
    return widget.wallet.name;
  }

  String _getWeekday(int weekday) {
    switch (weekday) {
      case 1:
        return 'Thứ hai';
      case 2:
        return 'Thứ ba';
      case 3:
        return 'Thứ tư';
      case 4:
        return 'Thứ năm';
      case 5:
        return 'Thứ sáu';
      case 6:
        return 'Thứ bảy';
      case 7:
        return 'Chủ nhật';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    String weekday = _getWeekday(_tx.date.weekday);
    String dateStr = '$weekday, ${DateFormat('dd/MM/yyyy').format(_tx.date)}';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Chi tiết giao dịch'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Sửa',
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => AddTransactionBottomSheet(
                  walletId: _tx.walletId,
                  transaction: _tx,
                ),
              ).then((updatedTx) {
                if (updatedTx != null && updatedTx is Transaction) {
                  setState(() => _tx = updatedTx);
                  widget.onEdit(updatedTx);
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Xóa',
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Xóa giao dịch?'),
                  content: const Text(
                    'Bạn có chắc chắn muốn xóa giao dịch này?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('HỦY'),
                    ),
                    TextButton(
                      onPressed: () {
                        widget.onDelete(_tx.id);
                        Navigator.pop(ctx); // Đóng Dialog
                        Navigator.pop(context); // Trở về màn hình trước
                      },
                      child: const Text(
                        'XÓA',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 32),
          CircleAvatar(
            radius: 40,
            backgroundColor: Colors.grey.shade100,
            child: Icon(
              // ignore: non_const_argument_for_const_parameter
              IconData(widget.categoryIconCode, fontFamily: 'MaterialIcons'),
              size: 48,
              color: Colors.teal,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _tx.category,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            '${_tx.isIncome ? "+" : "-"}${currencyFormat.format(_tx.amount)}',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: _tx.isIncome ? Colors.green : Colors.red,
            ),
          ),
          const SizedBox(height: 32),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.notes, color: Colors.grey),
            title: Text(_tx.title.isNotEmpty ? _tx.title : 'Không có ghi chú'),
          ),
          const Divider(height: 1, indent: 56),
          ListTile(
            leading: const Icon(Icons.calendar_today, color: Colors.grey),
            title: Text(dateStr),
          ),
          const Divider(height: 1, indent: 56),
          ListTile(
            leading: const Icon(
              Icons.account_balance_wallet,
              color: Colors.grey,
            ),
            title: Text(_getWalletName(_tx.walletId)),
          ),
          const Divider(height: 1, indent: 56),
          const ListTile(
            leading: Icon(Icons.people, color: Colors.grey),
            title: Text(
              'Người cùng tham gia',
              style: TextStyle(color: Colors.grey),
            ),
            subtitle: Text('Không có'),
          ),
          const Divider(height: 1, indent: 56),
        ],
      ),
    );
  }
}
