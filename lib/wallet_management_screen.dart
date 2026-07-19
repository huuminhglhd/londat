import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:my_first_app/wallet.dart';
import 'package:my_first_app/add_edit_wallet_bottom_sheet.dart';

class WalletManagementScreen extends StatelessWidget {
  final List<Wallet> wallets;
  final double Function(String) calculateBalance;
  final ValueChanged<Wallet> onSaveWallet;
  final ValueChanged<String> onDeleteWallet;
  final ValueChanged<String> onSetDefaultWallet;
  final String defaultWalletId;

  const WalletManagementScreen({
    super.key,
    required this.wallets,
    required this.calculateBalance,
    required this.onSaveWallet,
    required this.onDeleteWallet,
    required this.onSetDefaultWallet,
    required this.defaultWalletId,
  });

  void _showWalletOptions(BuildContext context, Wallet w) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.star, color: Colors.amber),
                title: const Text('Đặt làm ví mặc định'),
                onTap: () {
                  Navigator.pop(ctx);
                  onSetDefaultWallet(w.id);
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.blue),
                title: const Text('Sửa'),
                onTap: () {
                  Navigator.pop(ctx);
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => AddEditWalletBottomSheet(existingWallet: w),
                  ).then((value) {
                    if (value != null && value is Wallet) {
                      onSaveWallet(value);
                    }
                  });
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Xóa'),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDelete(context, w);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, Wallet w) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa ví?'),
        content: Text(
          'Bạn có muốn xóa ví "${w.name}"? Bạn cũng sẽ xóa tất cả các giao dịch liên quan đến ví này.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('HỦY'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onDeleteWallet(w.id);
            },
            child: const Text('XÓA', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài Khoản Của Tôi'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
      ),
      body: ValueListenableBuilder(
        valueListenable: Hive.box('wallets_box').listenable(),
        builder: (context, box, child) {
          final List<Wallet> currentWallets = [];
          for (var item in box.values) {
            currentWallets.add(Wallet.fromMap(item as Map));
          }

          if (currentWallets.isEmpty) {
            return const Center(child: Text('Chưa có ví nào.'));
          }

          final activeDefaultWalletId = Hive.box('settings_box').get(
            'default_wallet_id',
            defaultValue: defaultWalletId,
          );

          return ListView.builder(
            itemCount: currentWallets.length,
            itemBuilder: (ctx, idx) {
              final w = currentWallets[idx];
              double walletBalance = calculateBalance(w.id);
              bool isDefault = w.id == activeDefaultWalletId;

              return Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.grey.shade200,
                      child: Icon(
                        // ignore: non_const_argument_for_const_parameter
                        IconData(w.iconCode, fontFamily: 'MaterialIcons'),
                        color: Colors.teal.shade700,
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(
                          w.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        if (isDefault) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.star, color: Colors.amber, size: 18),
                        ],
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currencyFormat.format(walletBalance),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        if (w.bankAccountNumber.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'STK: ${w.bankAccountNumber}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.teal.shade700,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.more_vert),
                      onPressed: () => _showWalletOptions(context, w),
                    ),
                  ),
                  const Divider(height: 1, indent: 70),
                ],
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => const AddEditWalletBottomSheet(),
          ).then((value) {
            if (value != null && value is Wallet) {
              onSaveWallet(value);
            }
          });
        },
        backgroundColor: Colors.teal.shade600,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
