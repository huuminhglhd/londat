import 'dart:io';
import 'dart:isolate';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:my_first_app/transaction.dart';
import 'package:my_first_app/wallet.dart';
import 'package:my_first_app/add_transaction_bottom_sheet.dart';
import 'package:my_first_app/transaction_history_screen.dart';
import 'package:my_first_app/report_screen.dart';
import 'package:my_first_app/settings_screen.dart';
import 'package:my_first_app/ai_analysis_screen.dart';
import 'package:my_first_app/fun_features_screen.dart';
import 'package:my_first_app/notification_handler.dart';
import 'package:my_first_app/category_classifier.dart';
import 'package:my_first_app/category_model.dart';
import 'package:my_first_app/activity_log_model.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  List<Transaction> _transactions = [];
  late Box _txBox;
  late Box _walletBox;

  List<Wallet> _wallets = [];

  String _selectedWalletId = 'cash_wallet';
  DateTime? _selectedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );
  String _searchQuery = '';
  String _defaultWalletId = '';
  final ReceivePort _bankNotificationPort = ReceivePort();

  @override
  void initState() {
    super.initState();
    _txBox = Hive.box('transactions_box');
    _walletBox = Hive.box('wallets_box');
    _defaultWalletId = Hive.box(
      'settings_box',
    ).get('default_wallet_id', defaultValue: '');
    _loadWallets();
    _loadData();
    _setupNotifications();

    // Đăng ký cổng nhận dữ liệu từ background isolate
    IsolateNameServer.removePortNameMapping('_bank_notification_port_');
    IsolateNameServer.registerPortWithName(_bankNotificationPort.sendPort, '_bank_notification_port_');
    _bankNotificationPort.listen((message) {
      if (message is Map) {
        _handleBackgroundNotificationTransaction(message);
      }
    });

    _initWidgetChannel();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    IsolateNameServer.removePortNameMapping('_bank_notification_port_');
    _bankNotificationPort.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      Hive.box('settings_box').put('is_admin_mode', false);
    }
  }

  static final Set<String> _processedNotificationTxIds = {};
  static final List<({DateTime time, double amount, String description})> _recentTransactions = [];

  static bool _isDuplicateTransaction(double amount, String description) {
    final now = DateTime.now();
    // Tăng thời gian lưu vết giao dịch gần đây lên 60 giây để lọc trùng lặp hiệu quả hơn
    _recentTransactions.removeWhere((item) => now.difference(item.time).inSeconds > 60);
    for (var item in _recentTransactions) {
      if (item.amount == amount) {
        final desc1 = item.description.toLowerCase();
        final desc2 = description.toLowerCase();
        // Nếu giao dịch trùng số tiền trong vòng 60 giây, và thỏa mãn các điều kiện trùng lặp
        if (desc1 == desc2 ||
            desc1.contains(desc2) ||
            desc2.contains(desc1) ||
            now.difference(item.time).inSeconds < 15) {
          return true;
        }
      }
    }
    _recentTransactions.add((time: now, amount: amount, description: description));
    return false;
  }

  void _handleBackgroundNotificationTransaction(Map data) async {
    final String? uniqueId = data['uniqueId'];
    final double amount = data['amount'] ?? 0.0;
    final bool isIncome = data['isIncome'] ?? false;
    final String description = data['description'] ?? '';
    final String? fullText = data['fullText'];
    final String? packageName = data['packageName'];

    final settingsBox = Hive.box('settings_box');
    final defaultWalletId = settingsBox.get('notificationReaderWalletId', defaultValue: '');

    List<Wallet> walletsList = [];
    for (var item in _walletBox.values) {
      walletsList.add(Wallet.fromMap(item as Map));
    }

    String? targetWalletId;
    if (fullText != null) {
      targetWalletId = BankNotificationParser.findMatchingWalletId(
        packageName: packageName,
        notificationText: fullText,
        wallets: walletsList,
      );
    }
    targetWalletId ??= defaultWalletId.isNotEmpty ? defaultWalletId : null;

    if (targetWalletId == null && walletsList.isNotEmpty) {
      targetWalletId = walletsList.first.id;
    }

    if (targetWalletId == null) return;

    dynamic walletKey;
    Wallet? wallet;
    for (var k in _walletBox.keys) {
      final item = _walletBox.get(k);
      if (item == null) continue;
      final w = Wallet.fromMap(item as Map);
      if (w.id == targetWalletId) {
        walletKey = k;
        wallet = w;
        break;
      }
    }

    if (wallet == null) return;

    final String? txIdFromBackground = data['txId'];
    final txId = txIdFromBackground ?? (uniqueId != null ? 'tx_auto_$uniqueId' : 'tx_auto_${DateTime.now().millisecondsSinceEpoch}');
    if (_txBox.containsKey(txId) || _processedNotificationTxIds.contains(txId)) {
      // Đã tồn tại giao dịch này (tránh trùng lặp khi nhận tin nhắn)
      return;
    }

    if (_isDuplicateTransaction(amount, description)) {
      return;
    }

    _processedNotificationTxIds.add(txId);

    // Lấy danh sách nhóm của người dùng để phân loại tự động
    final catBox = Hive.box('categories_box');
    final rawCats = catBox.get('category_models');
    List<CategoryModel> categories = [];
    if (rawCats != null) {
      categories = (rawCats as List)
          .map((e) => CategoryModel.fromMap(e as Map))
          .toList();
    }

    // Phân loại nhóm tự động bằng AI / Từ khóa
    final String categoryName = await CategoryClassifier.classifyWithAi(
      description: description,
      isIncome: isIncome,
      categories: categories,
    );

    final deviceName = settingsBox.get('device_user_name', defaultValue: 'Chưa rõ') as String;
    final newTx = Transaction(
      id: txId,
      title: '[Tự động] $description',
      amount: amount,
      date: DateTime.now(),
      isIncome: isIncome,
      category: categoryName,
      walletId: targetWalletId,
      deviceName: deviceName,
    );

    wallet.balance += isIncome ? amount : -amount;
    await _txBox.put(newTx.id, newTx.toMap());
    await _walletBox.put(walletKey, wallet.toMap());

    _loadWallets();
    _loadData();

    // Bắn thông báo đẩy xác nhận ghi chép tự động thành công
    NotificationHandler.showLocalNotification(
      amount: amount,
      isIncome: isIncome,
      description: description,
      walletName: wallet.name,
    );

    if (mounted) {
      final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã tự động ghi nhận ${isIncome ? "+" : "-"}${currencyFormat.format(amount)} vào ví "${wallet.name}" từ thông báo ngân hàng! 💳',
          ),
          backgroundColor: Colors.teal.shade700,
        ),
      );
    }
  }



  static const _widgetChannel = MethodChannel('com.example.londat/widget');

  void _initWidgetChannel() {
    _widgetChannel.setMethodCallHandler((call) async {
      if (call.method == 'onWidgetAction') {
        final action = call.arguments as String?;
        if (action != null) {
          _handleWidgetAction(action);
        }
      }
    });

    // Check for initial action (cold start)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final action = await _widgetChannel.invokeMethod<String>('getWidgetAction');
      if (action != null) {
        _handleWidgetAction(action);
      }
    });
  }

  void _handleWidgetAction(String action) {
    if (!mounted) return;

    if (action == 'open') return;

    // Switch to first tab (Sổ giao dịch)
    setState(() {
      _selectedIndex = 0;
    });

    String type = 'expense';
    if (action == 'quick_income') {
      type = 'income';
    } else if (action == 'quick_expense') {
      type = 'expense';
    }

    _showQuickAddBottomSheet(type);
  }

  void _showQuickAddBottomSheet(String initialType) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddTransactionBottomSheet(
        walletId: _selectedWalletId,
        wallets: _wallets,
        initialType: initialType,
      ),
    ).then((value) {
      if (value != null) {
        if (value is Transaction) {
          _addTransaction(value);
        } else if (value is List<Transaction>) {
          for (var tx in value) {
            _addTransaction(tx);
          }
        }
      }
    });
  }

  void _setupNotifications() async {
    if (Platform.isAndroid) {
      final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
    _scheduleDailyReminder();
  }

  Future<void> _scheduleDailyReminder() async {
    final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
    const AndroidNotificationDetails androidNotificationDetails =
        AndroidNotificationDetails(
          'daily_reminder',
          'Nhắc nhở hàng ngày',
          channelDescription: 'Nhắc nhở nhập liệu lúc 8h tối',
          importance: Importance.max,
          priority: Priority.high,
        );
    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidNotificationDetails,
    );

    tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      20,
      0,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await flutterLocalNotificationsPlugin.zonedSchedule(
      0,
      'Đến giờ ghi chép rồi! 📝',
      'Bạn đã dành chút thời gian nhập các khoản thu chi hôm nay chưa?',
      scheduledDate,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  void _loadWallets() {
    final List<Wallet> loaded = [];
    final settingsBox = Hive.box('settings_box');
    final isAdminMode = settingsBox.get('is_admin_mode', defaultValue: false) as bool;
    for (var item in _walletBox.values) {
      final wallet = Wallet.fromMap(item as Map);
      if (!wallet.isPrivate || isAdminMode) {
        loaded.add(wallet);
      }
    }
    setState(() {
      _wallets = loaded;
      if (_wallets.isNotEmpty) {
        if (_defaultWalletId.isEmpty ||
            !_wallets.any((w) => w.id == _defaultWalletId)) {
          _defaultWalletId = _wallets.first.id;
          Hive.box('settings_box').put('default_wallet_id', _defaultWalletId);
        }
        if (!_wallets.any((w) => w.id == _selectedWalletId)) {
          _selectedWalletId = _defaultWalletId;
        }
      }
    });
  }

  void _saveWallet(Wallet w) {
    final isEdit = _walletBox.containsKey(w.id);
    _walletBox.put(w.id, w.toMap());
    _loadWallets();
    if (isEdit) {
      _logActivity('Sửa ví', 'Sửa thông tin ví "${w.name}"');
    } else {
      _logActivity('Thêm ví', 'Tạo ví mới "${w.name}" với số dư ban đầu ${w.initialAmount}đ');
    }
  }

  void _loadData() {
    final List<Transaction> loaded = [];
    for (var item in _txBox.values) {
      loaded.add(Transaction.fromMap(item as Map));
    }
    loaded.sort((a, b) => b.date.compareTo(a.date));
    setState(() {
      _transactions = loaded;
    });
  }

  void _logActivity(String action, String details) async {
    final settingsBox = Hive.box('settings_box');
    final userName = settingsBox.get('device_user_name', defaultValue: 'Vợ') as String;
    final logId = 'log_${DateTime.now().microsecondsSinceEpoch}';
    final log = ActivityLog(
      id: logId,
      userName: userName,
      action: action,
      details: details,
      timestamp: DateTime.now(),
    );
    await Hive.box('activity_logs_box').put(logId, log.toMap());
  }

  List<Transaction> get _filteredTransactions {
    List<Transaction> filtered = List.from(_transactions);

    // Bỏ qua các giao dịch của ví bị loại trừ khỏi báo cáo
    filtered = filtered.where((tx) {
      final wallet = _wallets.firstWhere(
        (w) => w.id == tx.walletId,
        orElse: () => Wallet(id: '', name: '', initialAmount: 0, iconCode: 0),
      );
      return !wallet.excludeFromReport;
    }).toList();

    if (_selectedMonth != null) {
      filtered = filtered
          .where(
            (tx) =>
                tx.date.year == _selectedMonth!.year &&
                tx.date.month == _selectedMonth!.month,
          )
          .toList();
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((tx) {
        return tx.title.toLowerCase().contains(query) ||
            tx.category.toLowerCase().contains(query);
      }).toList();
    }
    return filtered;
  }

  double _calculateBalance(String walletId) {
    final wallet = _wallets.firstWhere(
      (w) => w.id == walletId,
      orElse: () => Wallet(
        id: '',
        name: '',
        initialAmount: 0,
        iconCode: 0xe237, // Mã hằng số của Icons.error
      ),
    );
    return wallet.balance;
  }


  double get _totalBalance {
    double total = 0;
    for (var w in _wallets) {
      if (!w.excludeFromReport) {
        total += w.balance;
      }
    }
    return total;
  }

  void _addTransaction(Transaction tx) {
    final isEdit = _txBox.containsKey(tx.id);
    if (isEdit) {
      final oldTx = Transaction.fromMap(_txBox.get(tx.id) as Map);
      // Giảm số dư ở ví cũ (hoàn tác thao tác cũ)
      final oldWalletMap = _walletBox.get(oldTx.walletId);
      if (oldWalletMap != null) {
        final oldWallet = Wallet.fromMap(oldWalletMap as Map);
        oldWallet.balance -= oldTx.isIncome ? oldTx.amount : -oldTx.amount;
        _walletBox.put(oldWallet.id, oldWallet.toMap());
      }

      // Tăng số dư ở ví mới (áp dụng thao tác mới)
      final newWalletMap = _walletBox.get(tx.walletId);
      if (newWalletMap != null) {
        final newWallet = Wallet.fromMap(newWalletMap as Map);
        newWallet.balance += tx.isIncome ? tx.amount : -tx.amount;
        _walletBox.put(newWallet.id, newWallet.toMap());
      }
    } else {
      // Giao dịch mới hoàn toàn
      final walletMap = _walletBox.get(tx.walletId);
      if (walletMap != null) {
        final wallet = Wallet.fromMap(walletMap as Map);
        wallet.balance += tx.isIncome ? tx.amount : -tx.amount;
        _walletBox.put(wallet.id, wallet.toMap());
      }
    }

    _txBox.put(tx.id, tx.toMap());
    _loadWallets();
    _loadData();

    if (isEdit) {
      _logActivity('Sửa giao dịch', 'Sửa giao dịch "${tx.title}", số tiền: ${tx.amount}đ, loại: ${tx.isIncome ? "Thu" : "Chi"}');
    } else {
      _logActivity('Thêm giao dịch', 'Thêm giao dịch mới "${tx.title}", số tiền: ${tx.amount}đ, loại: ${tx.isIncome ? "Thu" : "Chi"}');
    }
  }

  void _deleteTransaction(String id) {
    final txMap = _txBox.get(id);
    if (txMap != null) {
      final tx = Transaction.fromMap(txMap as Map);
      final walletMap = _walletBox.get(tx.walletId);
      if (walletMap != null) {
        final wallet = Wallet.fromMap(walletMap as Map);
        wallet.balance -= tx.isIncome
            ? tx.amount
            : -tx.amount; // Hoàn tác thao tác
        _walletBox.put(wallet.id, wallet.toMap());
      }
      _logActivity('Xóa giao dịch', 'Xóa giao dịch "${tx.title}", số tiền: ${tx.amount}đ');
    }
    _txBox.delete(id);
    _loadWallets();
    _loadData();
  }

  void _deleteWallet(String id) {
    final walletMap = _walletBox.get(id);
    if (walletMap != null) {
      final w = Wallet.fromMap(walletMap as Map);
      _logActivity('Xóa ví', 'Xóa ví "${w.name}"');
    }
    _walletBox.delete(id);
    final txKeysToDelete = [];
    for (var key in _txBox.keys) {
      final tx = Transaction.fromMap(_txBox.get(key) as Map);
      if (tx.walletId == id) txKeysToDelete.add(key);
    }
    _txBox.deleteAll(txKeysToDelete);
    _loadWallets();
    _loadData();
  }



  void _setDefaultWallet(String id) {
    Hive.box('settings_box').put('default_wallet_id', id);
    setState(() => _defaultWalletId = id);
  }

  void _handleTransactionsDeleted(int month, int year) {
    _loadData(); // Tải lại dữ liệu để làm mới danh sách
    setState(() {
      _selectedIndex = 0; // Chuyển về Tab Sổ giao dịch
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã xóa thành công toàn bộ giao dịch của tháng $month/$year',
          ),
          backgroundColor: Colors.teal.shade700,
        ),
      );
    }
  }

  Future<void> _exportToCSV() async {
    try {
      List<String> rows = [];
      rows.add('\uFEFFID,Tiêu đề,Số tiền,Ngày,Loại,Danh mục,Ví');

      for (var tx in _transactions) {
        String title = tx.title.replaceAll(',', ' ');
        String type = tx.isIncome ? 'Thu nhập' : 'Chi tiêu';
        String dateStr = DateFormat('dd/MM/yyyy').format(tx.date);
        rows.add(
          '${tx.id},$title,${tx.amount},$dateStr,$type,${tx.category},${tx.walletId}',
        );
      }

      String csvContent = rows.join('\n');

      final directory = await getTemporaryDirectory();
      final path =
          '${directory.path}/MoneyLover_Export_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File(path);
      await file.writeAsString(csvContent);

      await Share.shareXFiles([
        XFile(path),
      ], text: 'Dữ liệu giao dịch Money Lover');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Lỗi xuất file: $e')));
      }
    }
  }

  Widget _buildOnboardingScreen() {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Thêm ví đầu tiên'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.account_balance_wallet,
                size: 80,
                color: Colors.teal,
              ),
              const SizedBox(height: 16),
              const Text(
                'Đầu tiên, hãy tạo ví',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {},
                child: const Text(
                  'ĐỔI HÌNH ĐẠI DIỆN',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên ví (vd: Tiền mặt, Thẻ...)',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số dư ban đầu',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (nameCtrl.text.trim().isNotEmpty) {
                      final w = Wallet(
                        id: 'wallet_${DateTime.now().millisecondsSinceEpoch}',
                        name: nameCtrl.text.trim(),
                        initialAmount: double.tryParse(amountCtrl.text) ?? 0,
                        iconCode: 0xe041,
                        balance: double.tryParse(amountCtrl.text) ?? 0,
                      );
                      _saveWallet(w);
                      _setDefaultWallet(w.id);
                      setState(() => _selectedWalletId = w.id);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'TẠO VÍ',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_wallets.isEmpty) {
      return _buildOnboardingScreen();
    }

    final List<Widget> screens = [
      TransactionHistoryScreen(
        wallets: _wallets,
        transactions: _transactions.where((tx) {
          final wallet = _wallets.firstWhere(
            (w) => w.id == tx.walletId,
            orElse: () => Wallet(id: '', name: '', initialAmount: 0, iconCode: 0),
          );
          return !wallet.excludeFromReport;
        }).toList(),
        selectedMonth: _selectedMonth,
        onMonthChanged: (val) => setState(() => _selectedMonth = val),
        searchQuery: _searchQuery,
        onSearchChanged: (val) => setState(() => _searchQuery = val),
        filteredTransactions: _filteredTransactions,
        onDeleteTransaction: _deleteTransaction,
        onEditTransaction: _addTransaction,
      ),
      ReportScreen(
        transactions: _transactions
            .where((tx) => tx.walletId == _selectedWalletId)
            .toList(),
        totalBalance: _totalBalance,
        onDeleteTransaction: _deleteTransaction,
        onEditTransaction: _addTransaction,
      ),
      const FunFeaturesScreen(),
      const AiAnalysisScreen(),
      SettingsScreen(
        wallets: _wallets,
        calculateBalance: _calculateBalance,
        onSaveWallet: _saveWallet,
        onDeleteWallet: _deleteWallet,
        onSetDefaultWallet: _setDefaultWallet,
        defaultWalletId: _defaultWalletId,
        onTransactionsDeleted: _handleTransactionsDeleted,
        onExportCSV: _exportToCSV,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.assignment),
            label: 'Sổ giao dịch',
          ),
          NavigationDestination(icon: Icon(Icons.pie_chart), label: 'Báo cáo'),
          NavigationDestination(icon: Icon(Icons.savings), label: 'Heo đất & Quẻ vui'),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome),
            label: 'Trợ lý AI',
          ),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Thiết lập'),
        ],
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => AddTransactionBottomSheet(
                    walletId: _selectedWalletId,
                    wallets: _wallets,
                  ),
                ).then((value) {
                  if (value != null) {
                    if (value is Transaction) {
                      _addTransaction(value);
                    } else if (value is List<Transaction>) {
                      for (var tx in value) {
                        _addTransaction(tx);
                      }
                    }
                  }
                });
              },
              backgroundColor: Colors.teal.shade600,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }
}
