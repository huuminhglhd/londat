import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:my_first_app/transaction.dart';
import 'package:my_first_app/wallet.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:my_first_app/category_model.dart';
import 'package:my_first_app/transaction_detail_screen.dart';

class TransactionHistoryScreen extends StatefulWidget {
  final List<Wallet> wallets;
  final List<Transaction> transactions;
  final DateTime? selectedMonth;
  final ValueChanged<DateTime?> onMonthChanged;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final List<Transaction> filteredTransactions;
  final ValueChanged<String> onDeleteTransaction;
  final ValueChanged<Transaction> onEditTransaction;
  final Future<void> Function(String)? onSyncWallet; // Callback đồng bộ ví

  const TransactionHistoryScreen({
    super.key,
    required this.wallets,
    required this.transactions,
    required this.selectedMonth,
    required this.onMonthChanged,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.filteredTransactions,
    required this.onDeleteTransaction,
    required this.onEditTransaction,
    this.onSyncWallet,
  });

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  bool _isSearching = false;
  bool _isSyncing = false; // Trạng thái đang đồng bộ API ngân hàng
  final TextEditingController _searchController = TextEditingController();
  late PageController _pageController;
  int _currentPageIndex = 0;
  final int _baseYear = 2020;
  final int _totalMonths = 1200; // Cho phép cuộn tới 100 năm
  String _selectedDevice = 'Tất cả';
  String _currentDeviceName = 'Thiết bị';

  /// Chuẩn hoá tên thiết bị: dữ liệu cũ không có deviceName sẽ được coi là
  /// thuộc thiết bị hiện tại.
  String _normalizeName(String raw) {
    if (raw.isEmpty || raw == 'Thiết bị chưa rõ') return _currentDeviceName;
    return raw;
  }

  List<String> _getUniqueDevices() {
    final Set<String> devices = {};
    for (var tx in widget.transactions) {
      devices.add(_normalizeName(tx.deviceName));
    }
    final sorted = devices.toList()..sort();
    return ['Tất cả', ...sorted];
  }

  bool _matchDevice(Transaction tx) {
    if (_selectedDevice == 'Tất cả') return true;
    return _normalizeName(tx.deviceName) == _selectedDevice;
  }

  Widget _buildDeviceMenuButton() {
    final devices = _getUniqueDevices();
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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

  @override
  void initState() {
    super.initState();
    _currentDeviceName = Hive.box('settings_box')
        .get('device_user_name', defaultValue: 'Thiết bị') as String;
    _searchController.text = widget.searchQuery;
    if (widget.searchQuery.isNotEmpty) {
      _isSearching = true;
    }

    DateTime initialDate = widget.selectedMonth ?? DateTime.now();
    _currentPageIndex =
        (initialDate.year - _baseYear) * 12 + initialDate.month - 1;
    _pageController = PageController(initialPage: _currentPageIndex);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _selectMonthYear(BuildContext context) async {
    DateTime initialDate = widget.selectedMonth ?? DateTime.now();
    int tempYear = initialDate.year;
    int tempMonth = initialDate.month;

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
                        onPressed: tempYear > _baseYear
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
                        onPressed: tempYear < _baseYear + (_totalMonths ~/ 12) - 1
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
      int targetIndex = (selected.year - _baseYear) * 12 + selected.month - 1;
      if (targetIndex >= 0 && targetIndex < _totalMonths) {
        _pageController.animateToPage(
          targetIndex,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
        widget.onMonthChanged(selected);
      }
    }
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

  int _getCategoryIcon(String categoryName) {
    final box = Hive.box('categories_box');
    final rawData = box.get('category_models');
    if (rawData != null) {
      for (var item in rawData) {
        final cat = CategoryModel.fromMap(item as Map);
        if (cat.name == categoryName) return cat.iconCode;
      }
    }
    return 0xe148; // Icons.category mặc định
  }





  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

    return Scaffold(
      appBar: _isSearching
          ? AppBar(
              backgroundColor: Colors.teal.shade700,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  setState(() {
                    _isSearching = false;
                    _searchController.clear();
                  });
                  widget.onSearchChanged('');
                },
              ),
              title: TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Tìm kiếm tiêu đề, hạng mục...',
                  hintStyle: TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                ),
                onChanged: widget.onSearchChanged,
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.clear, color: Colors.white),
                  onPressed: () {
                    _searchController.clear();
                    widget.onSearchChanged('');
                  },
                ),
              ],
            )
          : AppBar(
              title: InkWell(
                onTap: () => _selectMonthYear(context),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.calendar_month, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      widget.selectedMonth != null
                          ? 'Tháng ${widget.selectedMonth!.month}/${widget.selectedMonth!.year}'
                          : 'Chọn tháng/năm',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_drop_down, color: Colors.white),
                  ],
                ),
              ),
              backgroundColor: Colors.teal.shade700,
              centerTitle: true,
              actions: [
                if (widget.wallets.any((w) => w.bankProvider != 'none' && w.apiKey.isNotEmpty))
                  _isSyncing
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                        )
                      : IconButton(
                          icon: const Icon(Icons.sync, color: Colors.white),
                          tooltip: 'Đồng bộ giao dịch ngân hàng',
                          onPressed: widget.onSyncWallet == null
                              ? null
                              : () async {
                                  setState(() => _isSyncing = true);
                                  try {
                                    final syncable = widget.wallets
                                        .where((w) => w.bankProvider != 'none' && w.apiKey.isNotEmpty)
                                        .toList();
                                    for (var w in syncable) {
                                      await widget.onSyncWallet!(w.id);
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() => _isSyncing = false);
                                    }
                                  }
                                },
                        ),
                IconButton(
                  icon: const Icon(Icons.search, color: Colors.white),
                  tooltip: 'Tìm kiếm',
                  onPressed: () {
                    setState(() {
                      _isSearching = true;
                    });
                  },
                ),
                _buildDeviceMenuButton(),
              ],
            ),
      body: PageView.builder(
              controller: _pageController,
              itemCount: _totalMonths,
              onPageChanged: (index) {
                setState(() => _currentPageIndex = index);
                DateTime newMonth = DateTime(
                  _baseYear + index ~/ 12,
                  (index % 12) + 1,
                );
                widget.onMonthChanged(
                  newMonth,
                ); // Cập nhật state cho parent nếu cần
              },
              itemBuilder: (context, index) {
                DateTime monthDate = DateTime(
                  _baseYear + index ~/ 12,
                  (index % 12) + 1,
                );

                List<Transaction> txsInMonth = widget.transactions.where((tx) {
                  final wallet = widget.wallets.firstWhere(
                    (w) => w.id == tx.walletId,
                    orElse: () => Wallet(id: '', name: 'Ví ẩn', initialAmount: 0, iconCode: 0),
                  );
                  if (wallet.excludeFromReport) return false;

                  if (!_matchDevice(tx)) return false;

                  return tx.date.year == monthDate.year &&
                      tx.date.month == monthDate.month &&
                      (widget.searchQuery.isEmpty ||
                          tx.title.toLowerCase().contains(
                            widget.searchQuery.toLowerCase(),
                          ) ||
                          tx.category.toLowerCase().contains(
                            widget.searchQuery.toLowerCase(),
                          ));
                }).toList();

                // Sắp xếp các giao dịch trong tháng theo ngày tháng tăng dần (cũ nhất ở trên)
                txsInMonth.sort((a, b) => a.date.compareTo(b.date));

                 // Tính tổng thu, chi trong tháng
                 double totalIncome = 0;
                 double totalExpense = 0;
                 for (var tx in txsInMonth) {
                   if (tx.category == 'Chuyển tiền') continue;
                   if (tx.isIncome) {
                     totalIncome += tx.amount;
                   } else {
                     totalExpense += tx.amount;
                   }
                 }


                 // Tính số dư đầu kỳ (Opening Balance) của tháng
                 double openingBalance = 0;
                 for (var w in widget.wallets) {
                   if (w.excludeFromReport) continue;
                   double bal = w.initialAmount;
                   for (var tx in widget.transactions) {
                     if (_matchDevice(tx) && tx.walletId == w.id && tx.date.isBefore(DateTime(monthDate.year, monthDate.month, 1))) {
                       bal += tx.isIncome ? tx.amount : -tx.amount;
                     }
                   }
                   openingBalance += bal;
                 }

                 // Tính số dư cuối kỳ (Ending Balance) của tháng
                 double endingBalance = 0;
                 for (var w in widget.wallets) {
                   if (w.excludeFromReport) continue;
                   double bal = w.initialAmount;
                   for (var tx in widget.transactions) {
                     if (_matchDevice(tx) && tx.walletId == w.id && tx.date.isBefore(DateTime(monthDate.year, monthDate.month + 1, 1))) {
                       bal += tx.isIncome ? tx.amount : -tx.amount;
                     }
                   }
                   endingBalance += bal;
                 }

                // Gom nhóm giao dịch theo ngày
                Map<String, List<Transaction>> grouped = {};
                for (var tx in txsInMonth) {
                  String dayStr = DateFormat('yyyy-MM-dd').format(tx.date);
                  if (grouped[dayStr] == null) {
                    grouped[dayStr] = [];
                  }
                  grouped[dayStr]!.add(tx);
                }
                List<String> sortedDays = grouped.keys.toList();
                sortedDays.sort((a, b) => a.compareTo(b));

                List<Widget> listItems = [];

                // 2. Thêm Danh sách gom nhóm
                for (String dayStr in sortedDays) {
                  DateTime dayDate = DateTime.parse(dayStr);
                  final today = DateTime.now();
                  final isToday = dayDate.year == today.year &&
                      dayDate.month == today.month &&
                      dayDate.day == today.day;
                  List<Transaction> dailyTxs = grouped[dayStr]!;
                  double dailyIncome = 0;
                  double dailyExpense = 0;
                  for (var tx in dailyTxs) {
                    if (tx.category == 'Chuyển tiền') continue;
                    if (tx.isIncome) {
                      dailyIncome += tx.amount;
                    } else {
                      dailyExpense += tx.amount;
                    }
                  }


                  List<Widget> dayChildren = [];

                  // Thêm các Row Giao dịch
                  for (var tx in dailyTxs) {
                    int catIcon = _getCategoryIcon(tx.category);
                    final wallet = widget.wallets.firstWhere(
                      (w) => w.id == tx.walletId,
                      orElse: () => Wallet(id: '', name: 'Ví ẩn', initialAmount: 0, iconCode: 0),
                    );
                    final String walletName = wallet.name;

                    dayChildren.add(
                      ListTile(
                        dense: true,
                        visualDensity: const VisualDensity(horizontal: 0, vertical: -3),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 0,
                        ),
                        leading: CircleAvatar(
                          radius: 13,
                          backgroundColor: Colors.grey.shade100,
                          child: Icon(
                          // ignore: non_const_argument_for_const_parameter
                          IconData(catIcon, fontFamily: 'MaterialIcons'),
                          color: Colors.teal,
                          size: 15,
                        ),
                        ),
                        title: Text(
                          tx.category,
                          style: const TextStyle(
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          '${tx.title.isNotEmpty ? tx.title : "Không có ghi chú"} • $walletName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TransactionDetailScreen(
                                transaction: tx,
                                wallet: wallet,
                                categoryIconCode: catIcon,
                                onDelete: widget.onDeleteTransaction,
                                onEdit: widget.onEditTransaction,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                    dayChildren.add(const Divider(height: 1, indent: 56));
                  }

                  // Thêm Header của Ngày bọc trong ExpansionTile
                  listItems.add(
                    Theme(
                      data: Theme.of(
                        context,
                      ).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        key: ValueKey(dayStr),
                        initiallyExpanded: isToday,
                        visualDensity: VisualDensity.compact,
                        tilePadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 0,
                        ),
                        title: Row(
                          children: [
                            Text(
                              DateFormat('dd').format(dayDate),
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getWeekday(dayDate.weekday),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  'tháng ${dayDate.month} ${dayDate.year}',
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: dailyIncome > 0 && dailyExpense > 0
                                    ? Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '+${currencyFormat.format(dailyIncome)}',
                                            style: const TextStyle(
                                              color: Colors.green,
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '-${currencyFormat.format(dailyExpense)}',
                                            style: const TextStyle(
                                              color: Colors.red,
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      )
                                    : dailyIncome > 0
                                        ? Text(
                                            '+${currencyFormat.format(dailyIncome)}',
                                            style: const TextStyle(
                                              color: Colors.green,
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          )
                                        : dailyExpense > 0
                                            ? Text(
                                                '-${currencyFormat.format(dailyExpense)}',
                                                style: const TextStyle(
                                                  color: Colors.red,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              )
                                            : Text(
                                                currencyFormat.format(0),
                                                style: TextStyle(
                                                  color: Colors.grey.shade700,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                              ),
                            ),
                          ],
                        ),
                        children: dayChildren,
                      ),
                    ),
                  );
                }

                return Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.only(
                          bottom: 20,
                        ),
                        itemCount: listItems.length,
                        itemBuilder: (context, index) => listItems[index],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Colors.grey.shade200, width: 1),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 4,
                            offset: const Offset(0, -2),
                          ),
                        ],
                      ),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 72), // Chừa khoảng trống cho nút FAB
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Số dư đầu',
                                      style: TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.w500),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        currencyFormat.format(openingBalance),
                                        style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade700, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Container(width: 1, height: 24, color: Colors.grey.shade300),
                              ),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Tổng thu',
                                      style: TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.w500),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        '+${currencyFormat.format(totalIncome)}',
                                        style: const TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Container(width: 1, height: 24, color: Colors.grey.shade300),
                              ),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Tổng chi',
                                      style: TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.w500),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        '-${currencyFormat.format(totalExpense)}',
                                        style: const TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Container(width: 1, height: 24, color: Colors.grey.shade300),
                              ),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Số dư cuối',
                                      style: TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.w500),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        currencyFormat.format(endingBalance),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.teal.shade700,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
