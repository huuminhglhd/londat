import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:my_first_app/transaction.dart';
import 'package:my_first_app/wallet.dart';
import 'package:my_first_app/transaction_detail_screen.dart';

class ReportScreen extends StatefulWidget {
  final List<Transaction> transactions;
  final double totalBalance;
  final ValueChanged<String> onDeleteTransaction;
  final ValueChanged<Transaction> onEditTransaction;

  const ReportScreen({
    super.key,
    required this.transactions,
    required this.totalBalance,
    required this.onDeleteTransaction,
    required this.onEditTransaction,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  DateTime? _selectedMonth;
  String? _selectedWalletId;
  bool _isWalletInit = false;
  String _selectedDevice = 'Tất cả';
  String _currentDeviceName = 'Thiết bị';

  String _normalizeName(String raw) {
    if (raw.isEmpty || raw == 'Thiết bị chưa rõ') return _currentDeviceName;
    return raw;
  }

  bool _matchDevice(Transaction tx) {
    if (_selectedDevice == 'Tất cả') return true;
    return _normalizeName(tx.deviceName) == _selectedDevice;
  }

  List<String> _getUniqueDevices(List<Transaction> transactions) {
    final Set<String> devices = {};
    for (var tx in transactions) {
      devices.add(_normalizeName(tx.deviceName));
    }
    final sorted = devices.toList()..sort();
    return ['Tất cả', ...sorted];
  }

  Widget _buildDeviceMenuButton(List<Transaction> allTxs) {
    final devices = _getUniqueDevices(allTxs);
    if (!devices.contains(_selectedDevice)) _selectedDevice = 'Tất cả';

    final label = _selectedDevice == 'Tất cả' ? 'Tất cả' : _selectedDevice;
    return PopupMenuButton<String>(
      tooltip: 'Lọc theo thiết bị',
      offset: const Offset(0, 48),
      onSelected: (val) => setState(() => _selectedDevice = val),
      itemBuilder: (ctx) => devices
          .map((d) => PopupMenuItem<String>(
                value: d,
                child: Row(
                  children: [
                    Icon(
                      d == _selectedDevice ? Icons.check : Icons.devices,
                      size: 18,
                      color: d == _selectedDevice
                          ? Colors.teal.shade700
                          : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      d,
                      style: TextStyle(
                        fontWeight: d == _selectedDevice
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: d == _selectedDevice
                            ? Colors.teal.shade700
                            : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ))
          .toList(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.devices, color: Colors.white, size: 18),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600),
            ),
            const Icon(Icons.arrow_drop_down, color: Colors.white, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildBouncingText(
    String text,
    Object key,
    TextStyle style, {
    int? maxLines,
    TextOverflow? overflow,
  }) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      switchInCurve: Curves.elasticOut,
      transitionBuilder: (child, animation) {
        return ScaleTransition(
          scale: animation,
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      child: Text(
        text,
        key: ValueKey(key),
        style: style,
        maxLines: maxLines,
        overflow: overflow,
      ),
    );
  }

  void _showCategoryTransactions(
    BuildContext context,
    String categoryName,
    List<Transaction> transactions,
    int iconCode,
    Color color,
  ) {
    final catTxs = transactions
        .where((tx) => tx.category == categoryName)
        .toList();
    catTxs.sort((a, b) => a.date.compareTo(b.date));
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.grey.shade100,
                      child: Icon(
                        // ignore: non_const_argument_for_const_parameter
                        IconData(iconCode, fontFamily: 'MaterialIcons'),
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        categoryName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: catTxs.isEmpty
                    ? const Center(child: Text('Không có giao dịch nào'))
                    : ListView.builder(
                        itemCount: catTxs.length,
                        itemBuilder: (context, index) {
                          final tx = catTxs[index];
                          return ListTile(
                            dense: true,
                            visualDensity: VisualDensity.compact,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.grey.shade100,
                              child: Icon(
                                // ignore: non_const_argument_for_const_parameter
                                IconData(iconCode, fontFamily: 'MaterialIcons'),
                                color: color,
                                size: 16,
                              ),
                            ),
                            title: Text(
                              tx.title.isNotEmpty ? tx.title : tx.category,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              DateFormat('dd/MM/yyyy').format(tx.date),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                            trailing: Text(
                              '${tx.isIncome ? "+" : "-"}${currencyFormat.format(tx.amount)}',
                              style: TextStyle(
                                color: tx.isIncome ? Colors.green : Colors.red,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            onTap: () {
                              final walletBox = Hive.box('wallets_box');
                              final walletMap = walletBox.get(tx.walletId);
                              final wallet = walletMap != null
                                  ? Wallet.fromMap(walletMap as Map)
                                  : Wallet(
                                      id: '',
                                      name: 'Ví ẩn',
                                      initialAmount: 0,
                                      iconCode: 0,
                                    );
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TransactionDetailScreen(
                                    transaction: tx,
                                    wallet: wallet,
                                    categoryIconCode: iconCode,
                                    onDelete: widget.onDeleteTransaction,
                                    onEdit: widget.onEditTransaction,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }



  void _showWalletCategoryTransactions(
    BuildContext context,
    String categoryName,
    Wallet wallet,
    List<Transaction> transactions,
    int iconCode,
    Color color,
  ) {
    final catTxs = transactions
        .where((tx) => tx.category == categoryName)
        .toList();
    catTxs.sort((a, b) => a.date.compareTo(b.date));
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.grey.shade100,
                      child: Icon(
                        // ignore: non_const_argument_for_const_parameter
                        IconData(iconCode, fontFamily: 'MaterialIcons'),
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '$categoryName - ${wallet.name}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: catTxs.isEmpty
                    ? const Center(child: Text('Không có giao dịch nào'))
                    : ListView.builder(
                        itemCount: catTxs.length,
                        itemBuilder: (context, index) {
                          final tx = catTxs[index];
                          return ListTile(
                            dense: true,
                            visualDensity: VisualDensity.compact,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.grey.shade100,
                              child: Icon(
                                // ignore: non_const_argument_for_const_parameter
                                IconData(iconCode, fontFamily: 'MaterialIcons'),
                                color: color,
                                size: 16,
                              ),
                            ),
                            title: Text(
                              tx.title.isNotEmpty ? tx.title : tx.category,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              DateFormat('dd/MM/yyyy').format(tx.date),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                            trailing: Text(
                              '${tx.isIncome ? "+" : "-"}${currencyFormat.format(tx.amount)}',
                              style: TextStyle(
                                color: tx.isIncome ? Colors.green : Colors.red,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            onTap: () {
                              final walletBox = Hive.box('wallets_box');
                              final walletMap = walletBox.get(tx.walletId);
                              final txWallet = walletMap != null
                                  ? Wallet.fromMap(walletMap as Map)
                                  : Wallet(
                                      id: '',
                                      name: 'Ví ẩn',
                                      initialAmount: 0,
                                      iconCode: 0,
                                    );
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TransactionDetailScreen(
                                    transaction: tx,
                                    wallet: txWallet,
                                    categoryIconCode: iconCode,
                                    onDelete: widget.onDeleteTransaction,
                                    onEdit: widget.onEditTransaction,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showWalletTransactions(
    BuildContext context,
    Wallet wallet,
    List<Transaction> transactions,
  ) {
    final walletTxs = transactions
        .where((tx) => tx.walletId == wallet.id)
        .toList();

    double totalIncome = 0;
    double totalExpense = 0;
    Map<String, double> categoryAmounts = {};
    Map<String, double> incomeCategoryAmounts = {};

    for (var tx in walletTxs) {
      if (tx.category == 'Chuyển tiền') continue;
      if (tx.isIncome) {
        totalIncome += tx.amount;
        incomeCategoryAmounts[tx.category] =
            (incomeCategoryAmounts[tx.category] ?? 0) + tx.amount;
      } else {
        totalExpense += tx.amount;
        categoryAmounts[tx.category] =
            (categoryAmounts[tx.category] ?? 0) + tx.amount;
      }
    }

    final sortedExpenseCategories = categoryAmounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final sortedIncomeCategories = incomeCategoryAmounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final catBox = Hive.box('categories_box');
    final catRawData = catBox.get('category_models');
    Map<String, int> categoryIcons = {};
    if (catRawData != null) {
      for (var item in catRawData) {
        final catMap = item as Map;
        categoryIcons[catMap['name']] = catMap['iconCode'] ?? 0xe148;
      }
    }

    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.grey.shade100,
                      child: Icon(
                        // ignore: non_const_argument_for_const_parameter
                        IconData(wallet.iconCode, fontFamily: 'MaterialIcons'),
                        color: Colors.teal,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Báo cáo ví: ${wallet.name}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _selectedMonth != null
                                ? 'Tháng ${_selectedMonth!.month}/${_selectedMonth!.year}'
                                : 'Tất cả các tháng',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: walletTxs.isEmpty
                    ? const Center(child: Text('Không có giao dịch nào'))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                Column(
                                  children: [
                                    const Text(
                                      'Tổng Thu',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '+${currencyFormat.format(totalIncome)}',
                                      style: const TextStyle(
                                        color: Colors.green,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  width: 1,
                                  height: 30,
                                  color: Colors.grey.shade300,
                                ),
                                Column(
                                  children: [
                                    const Text(
                                      'Tổng Chi',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '-${currencyFormat.format(totalExpense)}',
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const Divider(),
                            const SizedBox(height: 12),
                            if (sortedExpenseCategories.isNotEmpty) ...[
                              const Text(
                                'Chi tiêu theo hạng mục',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ...sortedExpenseCategories.map((entry) {
                                int iconCode = categoryIcons[entry.key] ?? 0xe148;
                                double percentage = totalExpense > 0
                                    ? (entry.value / totalExpense)
                                    : 0;
                                return GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    _showWalletCategoryTransactions(
                                      context,
                                      entry.key,
                                      wallet,
                                      walletTxs,
                                      iconCode,
                                      Colors.red.shade400,
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 12.0),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor: Colors.grey.shade100,
                                          child: Icon(
                                            // ignore: non_const_argument_for_const_parameter
                                            IconData(iconCode, fontFamily: 'MaterialIcons'),
                                            color: Colors.red.shade400,
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Text(
                                                    entry.key,
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                  Text(
                                                    '-${currencyFormat.format(entry.value)}',
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 13,
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              LinearProgressIndicator(
                                                value: percentage,
                                                backgroundColor: Colors.grey.shade200,
                                                color: Colors.red.shade400,
                                                minHeight: 4,
                                                borderRadius: BorderRadius.circular(2),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 16),
                            ],
                            if (sortedIncomeCategories.isNotEmpty) ...[
                              const Text(
                                'Thu nhập theo hạng mục',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ...sortedIncomeCategories.map((entry) {
                                int iconCode = categoryIcons[entry.key] ?? 0xe148;
                                double percentage = totalIncome > 0
                                    ? (entry.value / totalIncome)
                                    : 0;
                                return GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    _showWalletCategoryTransactions(
                                      context,
                                      entry.key,
                                      wallet,
                                      walletTxs,
                                      iconCode,
                                      Colors.green.shade500,
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 12.0),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor: Colors.grey.shade100,
                                          child: Icon(
                                            // ignore: non_const_argument_for_const_parameter
                                            IconData(iconCode, fontFamily: 'MaterialIcons'),
                                            color: Colors.green.shade500,
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Text(
                                                    entry.key,
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                  Text(
                                                    '+${currencyFormat.format(entry.value)}',
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 13,
                                                      color: Colors.green,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              LinearProgressIndicator(
                                                value: percentage,
                                                backgroundColor: Colors.grey.shade200,
                                                color: Colors.green.shade400,
                                                minHeight: 4,
                                                borderRadius: BorderRadius.circular(2),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _selectMonthYear(BuildContext context) async {
    DateTime initialDate = _selectedMonth ?? DateTime.now();
    int tempYear = initialDate.year;
    int tempMonth = initialDate.month;
    final int baseYear = 2020;

    final selected = await showDialog<DateTime>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Chọn Tháng & Năm',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: tempYear > baseYear
                            ? () {
                                setDialogState(() {
                                  tempYear--;
                                });
                              }
                            : null,
                      ),
                      Text(
                        'Năm $tempYear',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: tempYear < baseYear + 100 - 1
                            ? () {
                                setDialogState(() {
                                  tempYear++;
                                });
                              }
                            : null,
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 280,
                    height: 200,
                    child: GridView.builder(
                      shrinkWrap: true,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        childAspectRatio: 1.2,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: 12,
                      itemBuilder: (context, index) {
                        int monthNum = index + 1;
                        bool isSelected = tempMonth == monthNum;
                        return InkWell(
                          onTap: () {
                            setDialogState(() {
                              tempMonth = monthNum;
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey.shade300,
                              ),
                            ),
                            child: Text(
                              'T$monthNum',
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected
                                    ? Colors.white
                                    : Theme.of(context).textTheme.bodyLarge?.color,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context, DateTime(0)); // special value to reset
                  },
                  child: const Text('Tất cả'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context, DateTime(tempYear, tempMonth));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Chọn'),
                ),
              ],
            );
          },
        );
      },
    );

    if (selected != null) {
      setState(() {
        if (selected.year == 0) {
          _selectedMonth = null;
        } else {
          _selectedMonth = selected;
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _currentDeviceName = Hive.box('settings_box')
        .get('device_user_name', defaultValue: 'Thiết bị') as String;
    _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');



    return ValueListenableBuilder(
      valueListenable: Hive.box('transactions_box').listenable(),
      builder: (context, box, child) {
        // Lấy dữ liệu từ Hive để tính số dư từng ví theo yêu cầu
        final walletBox = Hive.box('wallets_box');

        List<Wallet> allWallets = [];
        for (var item in walletBox.values) {
          allWallets.add(Wallet.fromMap(item as Map));
        }
        List<Wallet> visibleWallets = allWallets.where((w) => !w.excludeFromReport).toList();

        List<Transaction> allTxs = [];
        for (var item in box.values) {
          allTxs.add(Transaction.fromMap(item as Map));
        }

        if (!_isWalletInit) {
          if (widget.transactions.isNotEmpty) {
            _selectedWalletId = widget.transactions.first.walletId;
          }
          _isWalletInit = true;
        }

        if (_selectedWalletId != null &&
            !allWallets.any((w) => w.id == _selectedWalletId)) {
          _selectedWalletId = null;
        }

        // Tính toán số dư thực tế lũy kế dựa trên initialAmount và các giao dịch đến hết tháng được chọn
        Map<String, double> walletBalances = {};
        double calculatedTotalBalance = 0;

        for (var w in allWallets) {
          double bal = w.initialAmount;
          for (var tx in allTxs) {
            if (tx.walletId == w.id) {
              final matchDevice = _selectedDevice == 'Tất cả' || tx.deviceName == _selectedDevice;
              if (matchDevice && (_selectedMonth == null || tx.date.isBefore(DateTime(_selectedMonth!.year, _selectedMonth!.month + 1, 1)))) {
                bal += tx.isIncome ? tx.amount : -tx.amount;
              }
            }
          }
          walletBalances[w.id] = bal;
          if (_selectedWalletId == null) {
            if (!w.excludeFromReport) {
              calculatedTotalBalance += bal;
            }
          } else if (_selectedWalletId == w.id) {
            calculatedTotalBalance += bal;
          }
        }

        List<Transaction> filteredTransactions = _selectedWalletId != null
            ? allTxs.where((tx) => tx.walletId == _selectedWalletId).toList()
            : allTxs.where((tx) {
                final wallet = allWallets.firstWhere(
                  (w) => w.id == tx.walletId,
                  orElse: () => Wallet(id: '', name: '', initialAmount: 0, iconCode: 0),
                );
                return !wallet.excludeFromReport;
              }).toList();

        // Lọc theo thiết bị
        if (_selectedDevice != 'Tất cả') {
          filteredTransactions = filteredTransactions.where(_matchDevice).toList();
        }

        // ĐỒNG BỘ LOGIC LỌC NGÀY THÁNG
        if (_selectedMonth != null) {
          filteredTransactions = filteredTransactions
              .where(
                (tx) =>
                    tx.date.year == _selectedMonth!.year &&
                    tx.date.month == _selectedMonth!.month,
              )
              .toList();
        }

        // Tính toán Tổng Thu và Tổng Chi
        double totalIncome = 0;
        double totalExpense = 0;
        Map<String, double> categoryAmounts = {};
        Map<String, double> incomeCategoryAmounts = {};

        for (var tx in filteredTransactions) {
          // Bỏ qua các giao dịch chuyển tiền để không tính vào báo cáo Thu/Chi
          if (tx.category == 'Chuyển tiền') continue;

          if (tx.isIncome) {
            totalIncome += tx.amount;
            incomeCategoryAmounts[tx.category] =
                (incomeCategoryAmounts[tx.category] ?? 0) + tx.amount;
          } else {
            totalExpense += tx.amount;
            categoryAmounts[tx.category] =
                (categoryAmounts[tx.category] ?? 0) + tx.amount;
          }
        }

        // Tính toán dữ liệu cho Biểu đồ đường (Line Chart)
        List<double> chartData = [];
        if (_selectedMonth != null) {
          double openingBalance = 0;
          if (_selectedWalletId == null) {
            for (var w in allWallets) {
              if (!w.excludeFromReport) {
                openingBalance += w.initialAmount;
              }
            }
          } else {
            final w = allWallets.firstWhere((w) => w.id == _selectedWalletId, orElse: () => Wallet(id: '', name: '', initialAmount: 0, iconCode: 0));
            openingBalance = w.initialAmount;
          }
          for (var tx in allTxs) {
            final wallet = allWallets.firstWhere(
              (w) => w.id == tx.walletId,
              orElse: () => Wallet(id: '', name: '', initialAmount: 0, iconCode: 0),
            );
            final matchDevice = _matchDevice(tx);
            if (matchDevice && (_selectedWalletId == null ? !wallet.excludeFromReport : tx.walletId == _selectedWalletId)) {
              if (tx.date.isBefore(
                DateTime(_selectedMonth!.year, _selectedMonth!.month, 1),
              )) {
                openingBalance += tx.isIncome ? tx.amount : -tx.amount;
              }
            }
          }

          int daysInMonth = DateTime(
            _selectedMonth!.year,
            _selectedMonth!.month + 1,
            0,
          ).day;
          double currentBalance = openingBalance;

          for (int i = 1; i <= daysInMonth; i++) {
            double dailyNet = 0;
            for (var tx in filteredTransactions) {
              if (tx.date.day == i) {
                dailyNet += tx.isIncome ? tx.amount : -tx.amount;
              }
            }
            currentBalance += dailyNet;
            chartData.add(currentBalance);
          }
        } else {
          List<Transaction> walletTxs = _selectedWalletId != null
              ? allTxs.where((tx) => tx.walletId == _selectedWalletId).toList()
              : allTxs.where((tx) {
                  final wallet = allWallets.firstWhere(
                    (w) => w.id == tx.walletId,
                    orElse: () => Wallet(id: '', name: '', initialAmount: 0, iconCode: 0),
                  );
                  return !wallet.excludeFromReport;
                }).toList();

          if (_selectedDevice != 'Tất cả') {
            walletTxs = walletTxs.where(_matchDevice).toList();
          }

          if (walletTxs.isEmpty) {
            double initialBalance = 0;
            if (_selectedWalletId != null) {
              final w = allWallets.firstWhere((w) => w.id == _selectedWalletId, orElse: () => Wallet(id: '', name: '', initialAmount: 0, iconCode: 0));
              initialBalance = w.initialAmount;
            } else {
              for (var w in allWallets) {
                if (!w.excludeFromReport) {
                  initialBalance += w.initialAmount;
                }
              }
            }
            chartData.add(initialBalance);
          } else {
            List<Transaction> sortedAllTxs = List.from(walletTxs)
              ..sort((a, b) => a.date.compareTo(b.date));
            DateTime firstDate = sortedAllTxs.first.date;
            DateTime lastDate = DateTime.now();
            if (sortedAllTxs.last.date.isAfter(lastDate)) {
              lastDate = sortedAllTxs.last.date;
            }

            double currentBalance = 0;
            if (_selectedWalletId == null) {
              for (var w in allWallets) {
                if (!w.excludeFromReport) {
                  currentBalance += w.initialAmount;
                }
              }
            } else {
              final w = allWallets.firstWhere((w) => w.id == _selectedWalletId, orElse: () => Wallet(id: '', name: '', initialAmount: 0, iconCode: 0));
              currentBalance = w.initialAmount;
            }

            int currentY = firstDate.year;
            int currentM = firstDate.month;

            while (currentY < lastDate.year ||
                (currentY == lastDate.year && currentM <= lastDate.month)) {
              double monthlyNet = 0;
              for (var tx in sortedAllTxs) {
                if (tx.date.year == currentY && tx.date.month == currentM) {
                  monthlyNet += tx.isIncome ? tx.amount : -tx.amount;
                }
              }
              currentBalance += monthlyNet;
              chartData.add(currentBalance);

              currentM++;
              if (currentM > 12) {
                currentM = 1;
                currentY++;
              }
            }
          }
        }


        // Sắp xếp báo cáo chi tiêu và thu nhập theo hạng mục
        var sortedExpenseCategories = categoryAmounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        var sortedIncomeCategories = incomeCategoryAmounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        // Lấy map icon danh mục
        final catBox = Hive.box('categories_box');
        final catRawData = catBox.get('category_models');
        Map<String, int> categoryIcons = {};
        if (catRawData != null) {
          for (var item in catRawData) {
            final catMap = item as Map;
            categoryIcons[catMap['name']] = catMap['iconCode'] ?? 0xe148;
          }
        }

        return Scaffold(
          appBar: AppBar(
            title: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                value: _selectedWalletId,
                dropdownColor: Colors.teal.shade800,
                icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text(
                      'Tất cả các ví',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  ...visibleWallets.map(
                    (w) => DropdownMenuItem(
                      value: w.id,
                      child: Text(
                        w.name,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
                onChanged: (val) {
                  setState(() {
                    _selectedWalletId = val;
                  });
                },
              ),
            ),
            backgroundColor: Colors.teal.shade700,
            centerTitle: true,
            actions: [
              _buildDeviceMenuButton(allTxs),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // KHỐI 1: TỔNG TÀI SẢN VÀ CHỌN THÁNG
                Builder(
                  builder: (context) {
                    return Container(
                      margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.teal.shade500, Colors.teal.shade800],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.teal.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tổng số dư hiện tại',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _buildBouncingText(
                                currencyFormat.format(calculatedTotalBalance),
                                calculatedTotalBalance,
                                const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          InkWell(
                            onTap: () => _selectMonthYear(context),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _selectedMonth != null
                                        ? 'Tháng ${_selectedMonth!.month}/${_selectedMonth!.year}'
                                        : 'Tất cả các tháng',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_drop_down,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (visibleWallets.isNotEmpty) ...[
                  // KHỐI 2: CHI TIẾT VÍ
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      'Chi tiết ví',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  Builder(
                    builder: (context) {
                      final screenWidth = MediaQuery.of(context).size.width;
                      final walletCount = visibleWallets.length;
                      double cardWidth;
                      if (walletCount <= 3) {
                        cardWidth = (screenWidth - 24 - (walletCount - 1) * 6) / walletCount;
                      } else {
                        // Nếu có nhiều hơn 3 ví, hiển thị khoảng 2.5 ví và cho phép cuộn ngang
                        cardWidth = (screenWidth - 24 - 2 * 6) / 2.5;
                      }

                      return SizedBox(
                        height: 72,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          itemCount: walletCount,
                          itemBuilder: (ctx, index) {
                            final w = visibleWallets[index];
                            final bal = walletBalances[w.id] ?? 0;
                            // Lọc các giao dịch trong tháng đang chọn
                            List<Transaction> monthTxs = _selectedMonth != null
                                ? allTxs.where((tx) => tx.date.year == _selectedMonth!.year && tx.date.month == _selectedMonth!.month).toList()
                                : List.from(allTxs);

                            return Container(
                              width: cardWidth,
                              margin: EdgeInsets.only(
                                right: index == walletCount - 1 ? 0 : 6,
                              ),
                              child: Card(
                                elevation: 1.5,
                                margin: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: InkWell(
                                  onTap: () {
                                    _showWalletTransactions(context, w, monthTxs);
                                  },
                                  borderRadius: BorderRadius.circular(10),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                                    child: Opacity(
                                      opacity: w.excludeFromReport ? 0.6 : 1.0,
                                      child: Row(
                                        children: [
                                          Icon(
                                            IconData(
                                              // ignore: non_const_argument_for_const_parameter
                                              w.iconCode,
                                              fontFamily: 'MaterialIcons',
                                            ),
                                            color: Colors.teal.shade700,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        w.name,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: const TextStyle(
                                                          fontWeight: FontWeight.bold,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ),
                                                    if (w.excludeFromReport)
                                                      const Icon(
                                                        Icons.visibility_off,
                                                        size: 11,
                                                        color: Colors.grey,
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 2),
                                                _buildBouncingText(
                                                  currencyFormat.format(bal),
                                                  bal,
                                                  TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    color: bal >= 0
                                                        ? Colors.green.shade700
                                                        : Colors.red.shade700,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
                // KHỐI 3: BIỂU ĐỒ THU/CHI VÀ DONUT CHART
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withValues(alpha: 0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                const Text(
                                  'Tổng Thu',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                _buildBouncingText(
                                  '+${currencyFormat.format(totalIncome)}',
                                  totalIncome,
                                  const TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 30,
                            color: Colors.grey.shade300,
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                const Text(
                                  'Tổng Chi',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                _buildBouncingText(
                                  '-${currencyFormat.format(totalExpense)}',
                                  totalExpense,
                                  const TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 130,
                        width: 130,
                        child: CustomPaint(
                          painter: DonutChartPainter(totalIncome, totalExpense),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Thu nhập ròng',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                _buildBouncingText(
                                  currencyFormat.format(
                                    totalIncome - totalExpense,
                                  ),
                                  totalIncome - totalExpense,
                                  TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: (totalIncome - totalExpense) >= 0
                                        ? Colors.blue.shade700
                                        : Colors.red.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // KHỐI 4: BIỂU ĐỒ ĐƯỜNG (BIẾN ĐỘNG SỐ DƯ)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withValues(alpha: 0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Biến động số dư',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 150,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: LineChartPainter(
                            chartData,
                            Colors.teal.shade500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),


                // KHỐI 6: CHI TIẾT CHI TIÊU
                if (sortedExpenseCategories.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withValues(alpha: 0.15),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Chi tiêu theo hạng mục',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ...sortedExpenseCategories.map((entry) {
                          int iconCode = categoryIcons[entry.key] ?? 0xe148;
                          double percentage = totalExpense > 0
                              ? (entry.value / totalExpense)
                              : 0;
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _showCategoryTransactions(
                              context,
                              entry.key,
                              filteredTransactions,
                              iconCode,
                              Colors.red.shade400,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: Colors.grey.shade100,
                                    child: Icon(
                                      IconData(
                                        // ignore: non_const_argument_for_const_parameter
                                        iconCode,
                                        fontFamily: 'MaterialIcons',
                                      ),
                                      color: Colors.red.shade400,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              entry.key,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                              ),
                                            ),
                                            Text(
                                              '-${currencyFormat.format(entry.value)}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: Colors.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        LinearProgressIndicator(
                                          value: percentage,
                                          backgroundColor: Colors.grey.shade200,
                                          color: Colors.red.shade400,
                                          minHeight: 6,
                                          borderRadius: BorderRadius.circular(
                                            3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                // KHỐI 7: CHI TIẾT THU NHẬP
                if (sortedIncomeCategories.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withValues(alpha: 0.15),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Thu nhập theo hạng mục',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ...sortedIncomeCategories.map((entry) {
                          int iconCode = categoryIcons[entry.key] ?? 0xe148;
                          double percentage = totalIncome > 0
                              ? (entry.value / totalIncome)
                              : 0;
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _showCategoryTransactions(
                              context,
                              entry.key,
                              filteredTransactions,
                              iconCode,
                              Colors.green.shade500,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: Colors.grey.shade100,
                                    child: Icon(
                                      IconData(
                                        // ignore: non_const_argument_for_const_parameter
                                        iconCode,
                                        fontFamily: 'MaterialIcons',
                                      ),
                                      color: Colors.green.shade500,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              entry.key,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                              ),
                                            ),
                                            Text(
                                              '+${currencyFormat.format(entry.value)}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: Colors.green,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        LinearProgressIndicator(
                                          value: percentage,
                                          backgroundColor: Colors.grey.shade200,
                                          color: Colors.green.shade400,
                                          minHeight: 6,
                                          borderRadius: BorderRadius.circular(
                                            3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class DonutChartPainter extends CustomPainter {
  final double income;
  final double expense;

  DonutChartPainter(this.income, this.expense);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;

    double total = income + expense;
    if (total == 0) {
      paint.color = Colors.grey.shade300;
      canvas.drawArc(rect, 0, math.pi * 2, false, paint);
      return;
    }

    double startAngle = -math.pi / 2;

    // Expense Arc (Red)
    if (expense > 0) {
      paint.color = Colors.red.shade400;
      double sweepAngle = (expense / total) * math.pi * 2;
      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      startAngle += sweepAngle;
    }

    // Income Arc (Green)
    if (income > 0) {
      paint.color = Colors.green.shade400;
      double sweepAngle = (income / total) * math.pi * 2;
      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class LineChartPainter extends CustomPainter {
  final List<double> data;
  final Color color;

  LineChartPainter(this.data, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    if (data.length == 1) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2.5;
      canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        paint,
      );
      return;
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    double maxVal = data.reduce(math.max);
    double minVal = data.reduce(math.min);

    final diff = maxVal - minVal;
    if (diff == 0) {
      maxVal += 10;
      minVal -= 10;
    } else {
      maxVal += diff * 0.1;
      minVal -= diff * 0.1;
    }
    final range = maxVal - minVal;

    final path = Path();
    final widthStep = size.width / (data.length - 1);

    for (int i = 0; i < data.length; i++) {
      final x = i * widthStep;
      final normalizedY = (data[i] - minVal) / range;
      final y = size.height - (normalizedY * size.height);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);

    // Hiệu ứng đổ bóng mờ dưới đường biểu đồ
    final fillPath = Path.from(path);
    fillPath.lineTo(size.width, size.height);
    fillPath.lineTo(0, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
