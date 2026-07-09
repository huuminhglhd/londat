import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:local_auth/local_auth.dart';
import 'package:my_first_app/transaction.dart';
import 'package:my_first_app/wallet.dart';
import 'package:my_first_app/wallet_management_screen.dart';
import 'package:my_first_app/categories_management_screen.dart';
import 'package:flutter_notification_listener/flutter_notification_listener.dart';
import 'package:intl/intl.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:my_first_app/notification_handler.dart';
import 'package:my_first_app/backup_service.dart';
import 'package:my_first_app/debts_screen.dart';
import 'package:my_first_app/sync_service.dart';
import 'package:my_first_app/activity_logs_screen.dart';

class SettingsScreen extends StatefulWidget {
  final List<Wallet> wallets;
  final double Function(String) calculateBalance;
  final ValueChanged<Wallet> onSaveWallet;
  final ValueChanged<String> onDeleteWallet;
  final ValueChanged<String> onSetDefaultWallet;
  final String defaultWalletId;
  final Function(int, int) onTransactionsDeleted;
  final VoidCallback onExportCSV;

  const SettingsScreen({
    super.key,
    required this.wallets,
    required this.calculateBalance,
    required this.onSaveWallet,
    required this.onDeleteWallet,
    required this.onSetDefaultWallet,
    required this.defaultWalletId,
    required this.onTransactionsDeleted,
    required this.onExportCSV,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isAdminMode = false;
  String _deviceUserName = 'Vợ';
  int _versionTapCount = 0;
  DateTime? _lastVersionTapTime;
  final TextEditingController _userNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final settingsBox = Hive.box('settings_box');
    _isAdminMode = settingsBox.get('is_admin_mode', defaultValue: false) as bool;
    _deviceUserName = settingsBox.get('device_user_name', defaultValue: 'Vợ') as String;
    _userNameController.text = _deviceUserName;
  }

  @override
  void dispose() {
    _userNameController.dispose();
    super.dispose();
  }

  void _handleVersionTap() {
    final now = DateTime.now();
    if (_lastVersionTapTime == null ||
        now.difference(_lastVersionTapTime!) > const Duration(seconds: 2)) {
      _versionTapCount = 1;
    } else {
      _versionTapCount++;
    }
    _lastVersionTapTime = now;

    if (_versionTapCount >= 5) {
      _versionTapCount = 0;
      _showAdminPinDialog();
    }
  }

  void _showAdminPinDialog() {
    final pinCtrl = TextEditingController();
    final settingsBox = Hive.box('settings_box');
    final correctPin = settingsBox.get('admin_pin', defaultValue: '8888') as String;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_isAdminMode ? 'Khóa chế độ Quản trị?' : 'Kích hoạt chế độ Quản trị'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_isAdminMode
                ? 'Nhập mã PIN để khóa ứng dụng và chuyển về chế độ máy phụ (ẩn toàn bộ ví riêng tư và nhật ký hoạt động).'
                : 'Nhập mã PIN quản trị để hiển thị toàn bộ ví riêng tư, sổ nợ và nhật ký hoạt động của tất cả các máy.'),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Mã PIN bảo mật',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('HỦY'),
          ),
          ElevatedButton(
            onPressed: () {
              if (pinCtrl.text == correctPin) {
                Navigator.pop(ctx);
                setState(() {
                  _isAdminMode = !_isAdminMode;
                  settingsBox.put('is_admin_mode', _isAdminMode);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(_isAdminMode
                        ? 'Đã mở khóa chế độ Quản trị (Máy chính)!'
                        : 'Đã khóa chế độ Quản trị (Máy phụ)!'),
                    backgroundColor: _isAdminMode ? Colors.green : Colors.blueGrey,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mã PIN không chính xác! Vui lòng thử lại.'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('XÁC NHẬN'),
          ),
        ],
      ),
    );
  }

  void _showChangePinDialog() {
    final oldPinCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();
    final settingsBox = Hive.box('settings_box');
    final correctPin = settingsBox.get('admin_pin', defaultValue: '8888') as String;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đổi mã PIN Quản trị'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldPinCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Mã PIN hiện tại',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: newPinCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Mã PIN mới (4-6 số)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('HỦY'),
          ),
          ElevatedButton(
            onPressed: () {
              if (oldPinCtrl.text != correctPin) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Mã PIN hiện tại không đúng!'), backgroundColor: Colors.red),
                );
                return;
              }
              final newPin = newPinCtrl.text.trim();
              if (newPin.length < 4) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Mã PIN mới phải từ 4-6 ký tự!'), backgroundColor: Colors.red),
                );
                return;
              }
              settingsBox.put('admin_pin', newPin);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đổi mã PIN quản trị thành công!'), backgroundColor: Colors.green),
              );
            },
            child: const Text('LƯU'),
          ),
        ],
      ),
    );
  }

  void _showBackupRestoreDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        bool isProcessing = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(Icons.backup_rounded, color: Colors.teal.shade700),
                  const SizedBox(width: 10),
                  const Text(
                    'Sao lưu & Khôi phục',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              content: isProcessing
                  ? const SizedBox(
                      height: 150,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Đang xử lý dữ liệu...'),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tính năng này giúp bạn xuất toàn bộ dữ liệu (giao dịch, ví, cài đặt, mục tiêu heo đất) ra tệp tin JSON hoặc khôi phục từ tệp tin đã sao lưu trước đó.',
                          style: TextStyle(fontSize: 14, color: Colors.black87),
                        ),
                        const SizedBox(height: 16),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: Colors.teal.shade50,
                            child: Icon(Icons.upload_rounded, color: Colors.teal.shade700),
                          ),
                          title: const Text(
                            'Sao lưu dữ liệu',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text('Xuất dữ liệu hiện tại ra file JSON'),
                          onTap: () async {
                            setDialogState(() {
                              isProcessing = true;
                            });
                            final success = await BackupService.exportBackup();
                            if (!context.mounted) return;
                            setDialogState(() {
                              isProcessing = false;
                            });
                            if (success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Sao lưu dữ liệu thành công!')),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Không xuất được tệp sao lưu hoặc người dùng hủy.')),
                              );
                            }
                          },
                        ),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: Colors.red.shade50,
                            child: Icon(Icons.download_rounded, color: Colors.red.shade700),
                          ),
                          title: const Text(
                            'Khôi phục dữ liệu',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text('Nhập dữ liệu từ file JSON sao lưu'),
                          onTap: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: const Text('Cảnh báo khôi phục!'),
                                content: const Text(
                                  'Hành động này sẽ XÓA TOÀN BỘ dữ liệu hiện tại trên ứng dụng để thay thế bằng dữ liệu từ tệp sao lưu. Bạn có chắc chắn muốn tiếp tục không?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(c, false),
                                    child: const Text('Hủy'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(c, true),
                                    child: const Text(
                                      'Đồng ý khôi phục',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            );

                            if (confirm == true) {
                              if (!context.mounted) return;
                              setDialogState(() {
                                isProcessing = true;
                              });
                              final success = await BackupService.importBackup();
                              if (!context.mounted) return;
                              setDialogState(() {
                                isProcessing = false;
                              });

                              if (success == true) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                      'Khôi phục dữ liệu thành công! Hãy khởi động lại ứng dụng để cập nhật.',
                                    ),
                                    backgroundColor: Colors.teal.shade700,
                                    duration: const Duration(seconds: 4),
                                  ),
                                );
                                setState(() {});
                              } else if (success == false) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Tệp sao lưu không hợp lệ hoặc bị lỗi!'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
              actions: [
                TextButton(
                  onPressed: isProcessing ? null : () => Navigator.pop(ctx),
                  child: const Text('ĐÓNG'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      color: Colors.white,
      child: ListTile(
        leading: Icon(icon, color: Colors.teal.shade700),
        title: Text(title, style: const TextStyle(fontSize: 16)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Tài khoản'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.person, color: Colors.teal),
                const SizedBox(width: 16),
                const Expanded(
                  flex: 2,
                  child: Text(
                    'Tên người dùng thiết bị này',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _userNameController,
                    textAlign: TextAlign.end,
                    decoration: const InputDecoration(
                      hintText: 'Nhập tên người dùng...',
                      border: InputBorder.none,
                    ),
                    style: const TextStyle(fontSize: 16, color: Colors.teal, fontWeight: FontWeight.bold),
                    onChanged: (val) {
                      final cleanVal = val.trim();
                      _deviceUserName = cleanVal.isEmpty ? 'Người dùng' : cleanVal;
                      Hive.box('settings_box').put('device_user_name', _deviceUserName);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuItem(
            icon: Icons.account_balance_wallet,
            title: 'Ví của tôi',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => WalletManagementScreen(
                    wallets: widget.wallets,
                    calculateBalance: widget.calculateBalance,
                    onSaveWallet: widget.onSaveWallet,
                    onDeleteWallet: widget.onDeleteWallet,
                    onSetDefaultWallet: widget.onSetDefaultWallet,
                    defaultWalletId: widget.defaultWalletId,
                  ),
                ),
              );
            },
          ),
          _buildMenuItem(
            icon: Icons.category,
            title: 'Nhóm',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CategoriesManagementScreen(),
                ),
              );
            },
          ),
          _buildMenuItem(
            icon: Icons.book,
            title: 'Sổ nợ',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DebtsScreen(),
                ),
              );
            },
          ),
          _buildMenuItem(
            icon: Icons.download_rounded,
            title: 'Xuất dữ liệu Excel (CSV)',
            onTap: widget.onExportCSV,
          ),
          if (_isAdminMode) ...[
            _buildMenuItem(
              icon: Icons.history_toggle_off_rounded,
              title: 'Nhật ký hoạt động',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ActivityLogsScreen(),
                  ),
                );
              },
            ),
            _buildMenuItem(
              icon: Icons.lock_outline_rounded,
              title: 'Đổi mã PIN quản trị',
              onTap: _showChangePinDialog,
            ),
            _buildMenuItem(
              icon: Icons.backup_rounded,
              title: 'Sao lưu & Khôi phục dữ liệu',
              onTap: _showBackupRestoreDialog,
            ),
          ],
          _buildMenuItem(
            icon: Icons.settings,
            title: 'Cài đặt',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AppSystemSettingsScreen(
                    wallets: widget.wallets,
                    isAdminMode: _isAdminMode,
                    onSaveWallet: widget.onSaveWallet,
                    onTransactionsDeleted: widget.onTransactionsDeleted,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: _handleVersionTap,
            child: const Center(
              child: Text(
                'Phiên bản 1.0.0',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class AppSystemSettingsScreen extends StatefulWidget {
  final List<Wallet> wallets;
  final bool isAdminMode;
  final ValueChanged<Wallet> onSaveWallet;
  final Function(int, int) onTransactionsDeleted;

  const AppSystemSettingsScreen({
    super.key,
    required this.wallets,
    required this.isAdminMode,
    required this.onSaveWallet,
    required this.onTransactionsDeleted,
  });

  @override
  State<AppSystemSettingsScreen> createState() => _AppSystemSettingsScreenState();
}

class _AppSystemSettingsScreenState extends State<AppSystemSettingsScreen> {
  bool _isBiometricEnabled = false;
  final LocalAuthentication auth = LocalAuthentication();

  bool _isNotificationEnabled = false;
  String? _notificationWalletId;
  bool _hasNotificationPermission = false;

  String _geminiApiKey = '';
  bool _obscureGeminiKey = true;

  String _supabaseUrl = '';
  String _supabaseAnonKey = '';
  bool _obscureSupabaseKey = true;
  bool _isSyncingCloud = false;

  @override
  void initState() {
    super.initState();
    final settingsBox = Hive.box('settings_box');
    _isBiometricEnabled = settingsBox.get(
      'isBiometricEnabled',
      defaultValue: false,
    );
    _isNotificationEnabled = settingsBox.get(
      'isNotificationReaderEnabled',
      defaultValue: false,
    );
    _notificationWalletId = settingsBox.get(
      'notificationReaderWalletId',
      defaultValue: null,
    );

    if (_notificationWalletId != null &&
        !widget.wallets.any((w) => w.id == _notificationWalletId)) {
      _notificationWalletId = widget.wallets.isNotEmpty
          ? widget.wallets.first.id
          : null;
      settingsBox.put('notificationReaderWalletId', _notificationWalletId);
    } else if (_notificationWalletId == null && widget.wallets.isNotEmpty) {
      _notificationWalletId = widget.wallets.first.id;
      settingsBox.put('notificationReaderWalletId', _notificationWalletId);
    }

    _geminiApiKey =
        settingsBox.get('gemini_api_key', defaultValue: '') as String;
    _supabaseUrl =
        settingsBox.get('supabase_url', defaultValue: '') as String;
    _supabaseAnonKey =
        settingsBox.get('supabase_anon_key', defaultValue: '') as String;

    _checkNotificationPermission();
  }

  Future<void> _checkNotificationPermission() async {
    bool hasPermission = await NotificationsListener.hasPermission ?? false;
    if (mounted) {
      setState(() {
        _hasNotificationPermission = hasPermission;
      });
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      try {
        final bool didAuthenticate = await auth.authenticate(
          localizedReason: 'Xác thực để bật bảo mật sinh trắc học',
          options: const AuthenticationOptions(
            stickyAuth: true,
            biometricOnly: true,
          ),
        );
        if (didAuthenticate) {
          Hive.box('settings_box').put('isBiometricEnabled', true);
          if (mounted) setState(() => _isBiometricEnabled = true);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Không thể xác thực sinh trắc học trên thiết bị này.',
              ),
            ),
          );
        }
      }
    } else {
      Hive.box('settings_box').put('isBiometricEnabled', false);
      if (mounted) setState(() => _isBiometricEnabled = false);
    }
  }

  void _showDeleteByMonthDialog(BuildContext context) {
    int selectedMonth = DateTime.now().month;
    int selectedYear = DateTime.now().year;

    List<int> years = List.generate(11, (index) => 2020 + index);
    if (!years.contains(selectedYear)) {
      years.add(selectedYear);
      years.sort();
    }

    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Chọn tháng và năm'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Tháng:'),
                      DropdownButton<int>(
                        value: selectedMonth,
                        items: List.generate(12, (index) => index + 1)
                            .map(
                              (m) => DropdownMenuItem(
                                value: m,
                                child: Text('Tháng $m'),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => selectedMonth = val);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Năm:'),
                      DropdownButton<int>(
                        value: selectedYear,
                        items: years
                            .map(
                              (y) => DropdownMenuItem(
                                value: y,
                                child: Text(y.toString()),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => selectedYear = val);
                        },
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Hủy'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _showConfirmationDialog(
                      context,
                      selectedMonth,
                      selectedYear,
                    );
                  },
                  child: const Text('Tiếp tục'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showConfirmationDialog(BuildContext context, int month, int year) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Xác nhận xóa dữ liệu?'),
          content: Text(
            'Bạn có chắc chắn muốn xóa TOÀN BỘ giao dịch của Tháng $month/Năm $year không? Hành động này sẽ làm thay đổi số dư lũy kế và KHÔNG THỂ HOÀN TÁC!',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Quay lại'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _deleteTransactionsByMonth(month, year);
              },
              child: const Text('Xóa', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _deleteTransactionsByMonth(int month, int year) {
    final txBox = Hive.box('transactions_box');
    final walletBox = Hive.box('wallets_box');
    List<dynamic> keysToDelete = [];

    for (var key in txBox.keys) {
      final item = txBox.get(key);
      if (item != null) {
        final tx = Transaction.fromMap(item as Map);
        if (tx.date.month == month && tx.date.year == year) {
          keysToDelete.add(key);

          final walletMap = walletBox.get(tx.walletId);
          if (walletMap != null) {
            final wallet = Wallet.fromMap(walletMap as Map);
            wallet.balance -= tx.isIncome ? tx.amount : -tx.amount;
            walletBox.put(wallet.id, wallet.toMap());
          }
        }
      }
    }

    txBox.deleteAll(keysToDelete);
    widget.onTransactionsDeleted(month, year);
  }

  void _showSimulationDialog() {
    final controller = TextEditingController(
      text:
          'BIDV xin thông báo tới Quý khách\n'
          'Thời gian giao dịch: 12:19 20/06/2026\n'
          'Tài khoản thanh toán: 8806072012\n'
          'Số tiền GD: +5,000 VND\n'
          'Số dư cuối: 100,838 VND\n'
          'Nội dung giao dịch: TKThe :122834751, tai VPBank. BUI THI PHUONG HIEN chuyen tien -CTLNHIDI000015692466467-1/1-C RE-002\n'
          'Mã giao dịch: 0831yN4m-89zvQ24jD',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Giả lập thông báo ngân hàng'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Nhập nội dung tin nhắn thông báo (chứa từ khóa GD/TK/Số dư và số tiền dạng + hoặc - kèm VND/đ):',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Nhập tin nhắn ngân hàng...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('HỦY'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _simulateNotification(controller.text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('GỬI THỬ'),
          ),
        ],
      ),
    );
  }

  void _simulateNotification(String text) async {
    final parsed = BankNotificationParser.parse(text);
    if (parsed == null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Không nhận dạng được'),
          content: const Text(
            'Tin nhắn không khớp với cú pháp ngân hàng nào trong bộ lọc. '
            'Cần chứa các từ khóa như: TK, GD, số dư và số tiền dạng -50.000 VND hoặc +100.000đ.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('ĐÓNG'),
            ),
          ],
        ),
      );
      return;
    }

    final walletId = _notificationWalletId;
    if (walletId == null || walletId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn ví nhận giao dịch tự động trước.'),
        ),
      );
      return;
    }

    final txBox = Hive.box('transactions_box');
    final walletBox = Hive.box('wallets_box');

    final walletMap = walletBox.get(walletId);
    if (walletMap == null) return;
    final wallet = Wallet.fromMap(walletMap as Map);

    final deviceName = Hive.box('settings_box').get('device_user_name', defaultValue: 'Chưa rõ') as String;
    final newTx = Transaction(
      id: 'tx_auto_test_${DateTime.now().millisecondsSinceEpoch}',
      title: '[Giả lập] ${parsed.description}',
      amount: parsed.amount,
      date: DateTime.now(),
      isIncome: parsed.isIncome,
      category: parsed.isIncome ? 'Thu nhập khác' : 'Chi tiêu khác',
      walletId: walletId,
      deviceName: deviceName,
    );

    wallet.balance += parsed.isIncome ? parsed.amount : -parsed.amount;

    await txBox.put(newTx.id, newTx.toMap());
    await walletBox.put(wallet.id, wallet.toMap());

    widget.onSaveWallet(wallet);

    _showTestLocalNotification(parsed, wallet.name);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã ghi nhận thành công ${parsed.isIncome ? "+" : "-"}${NumberFormat.currency(locale: "vi_VN", symbol: "đ").format(parsed.amount)} vào ví "${wallet.name}"',
          ),
          backgroundColor: Colors.teal.shade700,
        ),
      );
    }
  }

  void _showTestLocalNotification(
    ParsedTransaction parsed,
    String walletName,
  ) async {
    final localNotifications = FlutterLocalNotificationsPlugin();
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final moneyStr =
        '${parsed.isIncome ? "+" : "-"}${currencyFormat.format(parsed.amount)}';

    final androidDetails = AndroidNotificationDetails(
      'auto_billing_channel',
      'Ghi chép tự động',
      channelDescription: 'Thông báo giả lập đọc tin nhắn',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    final details = NotificationDetails(android: androidDetails);

    await localNotifications.show(
      999,
      'Ghi chép tự động (Giả lập) 📝',
      'Đã ghi nhận $moneyStr vào ví "$walletName"',
      details,
    );
  }

  void _showNotificationLogsDialog() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final logBox = await Hive.openBox('notification_logs_box');
      final logs = logBox.values.toList().reversed.toList();
      await logBox.close();

      if (!mounted) return;
      Navigator.pop(context);

      showDialog(
        context: context,
        builder: (ctx) {
          return StatefulBuilder(
            builder: (context, setState) {
              return AlertDialog(
                title: const Row(
                  children: [
                    Icon(Icons.history, color: Colors.teal),
                    SizedBox(width: 8),
                    Text('Nhật ký nhận thông báo'),
                  ],
                ),
                content: SizedBox(
                  width: double.maxFinite,
                  height: 400,
                  child: logs.isEmpty
                      ? const Center(
                          child: Text(
                            'Chưa nhận được thông báo nào.\nNếu có thông báo mới, nhật ký sẽ tự động xuất hiện ở đây để hỗ trợ gỡ lỗi.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.separated(
                          itemCount: logs.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, index) {
                            final log = logs[index] as Map;
                            final String rawTime = log['timestamp'] ?? '';
                            String timeStr = '';
                            if (rawTime.isNotEmpty) {
                              final dt = DateTime.tryParse(rawTime);
                              if (dt != null) {
                                timeStr = DateFormat(
                                  'HH:mm:ss dd/MM',
                                ).format(dt);
                              }
                            }
                            final String pkg = log['packageName'] ?? '';
                            final String title = log['title'] ?? '';
                            final String text = log['text'] ?? '';
                            final String status = log['status'] ?? 'Không rõ';
                            final String error = log['error'] ?? '';

                            Color statusColor = Colors.grey;
                            if (status == 'Thành công') {
                              statusColor = Colors.green.shade700;
                            } else if (status.contains('Lỗi') ||
                                status.contains('lỗi')) {
                              statusColor = Colors.red.shade700;
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      timeStr,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          color: statusColor,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'App: $pkg',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Tiêu đề: $title',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Nội dung: $text',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                if (error.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Lỗi: $error',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.red.shade600,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                ),
                actions: [
                  if (logs.isNotEmpty)
                    TextButton(
                      onPressed: () async {
                        final lb = await Hive.openBox('notification_logs_box');
                        await lb.clear();
                        await lb.close();
                        setState(() {
                          logs.clear();
                        });
                      },
                      child: const Text(
                        'XÓA NHẬT KÝ',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('ĐÓNG'),
                  ),
                ],
              );
            },
          );
        },
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Lỗi mở nhật ký: $e')));
      }
    }
  }

  void _showSqlSchemaInstructions() {
    const sqlText = '''
-- Sao chép và chạy script này trong trang web Supabase của bạn (mục SQL Editor):

create table if not exists wallets (
  id text primary key,
  name text,
  "initialAmount" double precision,
  "iconCode" integer,
  type text,
  balance double precision,
  "bankProvider" text,
  "bankAccountNumber" text,
  "apiKey" text,
  "excludeFromReport" boolean
);

create table if not exists transactions (
  id text primary key,
  title text,
  amount double precision,
  date text,
  "isIncome" boolean,
  category text,
  "walletId" text,
  "deviceName" text
);

create table if not exists categories (
  id text primary key,
  name text,
  "isIncome" boolean,
  "iconCode" integer
);

create table if not exists savings (
  id text primary key,
  name text,
  "targetAmount" double precision,
  "currentAmount" double precision,
  deadline text,
  "walletId" text,
  "iconCode" integer
);

create table if not exists debts (
  id text primary key,
  name text,
  amount double precision,
  type text,
  date text,
  "dueDate" text,
  "isPaid" boolean,
  notes text
);

create table if not exists activity_logs (
  id text primary key,
  "actionType" text,
  details text,
  timestamp text,
  "userName" text
);
''';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cấu hình SQL cho Supabase'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Để đồng bộ hoạt động, bạn hãy đăng nhập vào Supabase, tạo một dự án mới, sau đó vào mục SQL Editor -> tạo New Query và dán toàn bộ đoạn mã SQL dưới đây rồi nhấn RUN:',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  sqlText,
                  style: TextStyle(fontFamily: 'Courier', fontSize: 11),
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Clipboard.setData(const ClipboardData(text: sqlText));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã sao chép mã SQL vào bộ nhớ tạm!')),
              );
            },
            child: const Text('SAO CHÉP MÃ SQL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ĐÓNG'),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      color: Colors.white,
      child: ListTile(
        leading: Icon(icon, color: Colors.teal.shade700),
        title: Text(title, style: const TextStyle(fontSize: 16)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Cài đặt hệ thống'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        children: [
          if (widget.isAdminMode) ...[
            _buildMenuItem(
              icon: Icons.delete_sweep_rounded,
              title: 'Xóa dữ liệu theo tháng',
              onTap: () => _showDeleteByMonthDialog(context),
            ),
            const SizedBox(height: 12),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.cloud_sync, color: Colors.blue.shade700),
                      const SizedBox(width: 12),
                      const Text(
                        'Đồng bộ đám mây (Supabase)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Dùng chung cơ sở dữ liệu Supabase để đồng bộ dữ liệu thời gian thực giữa thiết bị của vợ và chồng.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: _supabaseUrl,
                    decoration: const InputDecoration(
                      labelText: 'Supabase URL',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    onChanged: (val) {
                      Hive.box('settings_box').put('supabase_url', val.trim());
                      _supabaseUrl = val.trim();
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: _supabaseAnonKey,
                    obscureText: _obscureSupabaseKey,
                    decoration: InputDecoration(
                      labelText: 'Supabase Anon Key',
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureSupabaseKey
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureSupabaseKey = !_obscureSupabaseKey;
                          });
                        },
                      ),
                    ),
                    onChanged: (val) {
                      Hive.box('settings_box').put('supabase_anon_key', val.trim());
                      _supabaseAnonKey = val.trim();
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: _isSyncingCloud
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Icon(Icons.sync_rounded),
                          label: Text(_isSyncingCloud ? 'Đang đồng bộ...' : 'ĐỒNG BỘ NGAY'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue.shade700,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty || _isSyncingCloud
                              ? null
                              : () async {
                                  setState(() {
                                    _isSyncingCloud = true;
                                  });
                                  final success = await SyncService.syncAll();
                                  setState(() {
                                    _isSyncingCloud = false;
                                  });
                                  if (!context.mounted) return;
                                  if (success) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Đồng bộ dữ liệu đám mây thành công!'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                    setState(() {});
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Đồng bộ thất bại. Vui lòng kiểm tra lại cấu hình hoặc kết nối mạng!'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                },
                            ),
                          ),
                          const SizedBox(width: 10),
                          TextButton(
                            onPressed: _showSqlSchemaInstructions,
                            child: const Text('Xem cấu hình SQL'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
          ],
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.purple.shade700),
                    const SizedBox(width: 12),
                    const Text(
                      'Cấu hình Gemini AI',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Nhập API Key để kích hoạt tự động phân tích chi tiêu và tự động phân loại nhóm giao dịch bằng AI nâng cao.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: _geminiApiKey,
                  obscureText: _obscureGeminiKey,
                  decoration: InputDecoration(
                    labelText: 'Gemini API Key',
                    border: const OutlineInputBorder(),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureGeminiKey
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureGeminiKey = !_obscureGeminiKey;
                        });
                      },
                    ),
                  ),
                  onChanged: (val) {
                    Hive.box('settings_box').put('gemini_api_key', val.trim());
                    _geminiApiKey = val.trim();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            color: Colors.white,
            child: SwitchListTile(
              secondary: Icon(Icons.fingerprint, color: Colors.teal.shade700),
              title: const Text(
                'Bảo mật sinh trắc học',
                style: TextStyle(fontSize: 16),
              ),
              value: _isBiometricEnabled,
              onChanged: _toggleBiometric,
              activeThumbColor: Colors.teal,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    Icons.notifications_active,
                    color: Colors.teal.shade700,
                  ),
                  title: const Text(
                    'Tự động đọc thông báo ngân hàng',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Tự động ghi chép chi tiêu/thu nhập từ Momo, VCB, MB...',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _isNotificationEnabled,
                  onChanged: (val) async {
                    if (val) {
                      bool hasPermission =
                          await NotificationsListener.hasPermission ?? false;
                      if (!hasPermission) {
                        await NotificationsListener.openPermissionSettings();
                        Future.delayed(const Duration(seconds: 2), () {
                          _checkNotificationPermission();
                        });
                        return;
                      }

                      await NotificationsListener.startService(
                        foreground: false,
                        title: 'Lợn Đất',
                        description:
                            'Đang theo dõi thông báo biến động số dư...',
                      );
                    } else {
                      await NotificationsListener.stopService();
                    }

                    Hive.box(
                      'settings_box',
                    ).put('isNotificationReaderEnabled', val);
                    setState(() {
                      _isNotificationEnabled = val;
                    });
                  },
                  activeThumbColor: Colors.teal,
                ),
                if (_isNotificationEnabled) ...[
                  const Divider(indent: 16, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Trạng thái quyền hệ thống:',
                          style: TextStyle(fontSize: 14),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _hasNotificationPermission
                                ? Colors.green.shade100
                                : Colors.red.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _hasNotificationPermission
                                ? 'ĐÃ CẤP QUYỀN'
                                : 'CHƯA CẤP QUYỀN',
                            style: TextStyle(
                              color: _hasNotificationPermission
                                  ? Colors.green
                                  : Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!_hasNotificationPermission)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: TextButton.icon(
                        onPressed: () async {
                          await NotificationsListener.openPermissionSettings();
                          Future.delayed(const Duration(seconds: 2), () {
                            _checkNotificationPermission();
                          });
                        },
                        icon: const Icon(Icons.settings, size: 18),
                        label: const Text('Mở Cài đặt hệ thống cấp quyền'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  const Divider(indent: 16, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: DropdownButtonFormField<String>(
                      initialValue: _notificationWalletId,
                      decoration: const InputDecoration(
                        labelText: 'Ví liên kết nhận giao dịch tự động',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      items: widget.wallets.map((w) {
                        return DropdownMenuItem(
                          value: w.id,
                          child: Text(w.name),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          Hive.box(
                            'settings_box',
                          ).put('notificationReaderWalletId', val);
                          setState(() {
                            _notificationWalletId = val;
                          });
                        }
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.bug_report),
                        label: const Text(
                          'Chạy thử giả lập thông báo ngân hàng',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange.shade800,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _showSimulationDialog,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.history),
                        label: const Text('Xem nhật ký nhận thông báo'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal.shade800,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _showNotificationLogsDialog,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
