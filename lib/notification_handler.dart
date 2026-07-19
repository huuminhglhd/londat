import 'dart:io';
import 'dart:isolate';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_notification_listener/flutter_notification_listener.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import 'package:my_first_app/category_classifier.dart';
import 'package:my_first_app/category_model.dart';
import 'package:my_first_app/transaction.dart';
import 'package:my_first_app/wallet.dart';

class ParsedTransaction {
  final double amount;
  final bool isIncome;
  final String description;

  ParsedTransaction({
    required this.amount,
    required this.isIncome,
    required this.description,
  });
}

class BankNotificationParser {
  // =========================================================================
  // CẤU HÌNH TỪ KHÓA CHO TỪNG NGÂN HÀNG (VIẾT TRÊN CODE)
  // Bạn có thể tự do thêm/bớt từ khóa nhận diện cho từng ngân hàng tại đây.
  // Khi thông báo có chứa từ khóa này, hệ thống sẽ ánh xạ vào ví có tên khớp với từ khóa trong danh sách này.
  // Ví dụ: Bạn có thể thêm số tài khoản, số thẻ hoặc bất kỳ chuỗi đặc trưng nào của thông báo.
  // =========================================================================
  static const Map<String, List<String>> bankKeywords = {
    'vietcombank': ['vietcombank', 'vcb', '1068595899', 'Số dư TK VCB'],
    'techcombank': ['techcombank', 'tcb', 'TCB'],
    'mbbank': ['mbbank', 'mb bank', 'tk 09xxx687'],
    'bidv': ['bidv', 'thời gian giao dịch', '8806072012'],
    'acb': ['acb', 'ACB'],
    'vietinbank': ['vietinbank', 'vietin'],
    'vpbank': ['vpbank', 'vp bank'],
    'tpbank': ['tpbank', 'tp bank'],
    'sacombank': ['sacombank'],
    'vib': ['vib'],
    'shb': ['shb'],
    'scb': ['scb'],
    'eximbank': ['eximbank'],
    'msb': ['msb'],
    'momo': ['momo'],
    'zalopay': ['zalopay', 'zalo'],
    'shopeepay': ['shopeepay'],
    'vetc': ['VETC', 'Giao dịch thành công'],
    'epass': ['epass'],
  };

  static ParsedTransaction? parse(String text) {
    final cleanText = text.toLowerCase();

    // Loại bỏ các tin nhắn quảng cáo, khuyến mãi, ưu đãi, gói vay, v.v.
    final promoKeywords = [
      'quảng cáo',
      'quang cao',
      'qc:',
      'qc ',
      'khuyến mãi',
      'khuyen mai',
      'khuyenmai',
      'ưu đãi',
      'uu dai',
      'uudai',
      'trúng thưởng',
      'trung thuong',
      'quay số',
      'quay so',
      'gói vay',
      'goi vay',
      'lãi suất chỉ từ',
      'lai suat chi tu',
      'lãi suất từ',
      'lai suat tu',
      'vay tiêu dùng',
      'vay tieu dung',
      'đăng ký vay',
      'dang ky vay',
      'giới thiệu bạn',
      'gioi thieu ban',
      'mở thẻ ngay',
      'mo the ngay',
      'nhận ngay',
      'nhan ngay',
      'nhận đến',
      'nhan den',
      'nhận tới',
      'nhan toi',
      'tặng đến',
      'tang den',
      'tặng tới',
      'tang toi',
      'nhập mã',
      'nhap ma',
      'hoàn tiền đến',
      'hoan tien den',
      'ưu đãi đến',
      'uu dai den',
    ];

    final isPromo = promoKeywords.any((keyword) => cleanText.contains(keyword));
    if (isPromo) return null;

    // Các từ khóa báo biến động số dư tài khoản phổ biến tại Việt Nam và các thương hiệu ngân hàng lớn
    final bankKeywords = [
      'gd',
      'tk',
      'số dư',
      'so du',
      'biến động',
      'bien dong',
      'chuyển khoản',
      'chuyen khoan',
      'rút tiền',
      'rut tien',
      'nạp tiền',
      'nap tien',
      'thanh toán',
      'thanh toan',
      'momo',
      'phát sinh',
      'phat sinh',
      'nhận tiền',
      'nhan tien',
      'chuyển tiền',
      'chuyen tien',
      'tài khoản',
      'tai khoan',
      'giao dịch',
      'giao dich',
      'vcb',
      'vietcombank',
      'tcb',
      'techcombank',
      'mbbank',
      'mb bank',
      'bidv',
      'agribank',
      'acb',
      'vietinbank',
      'vietin',
      'vpbank',
      'vp bank',
      'tpbank',
      'tp bank',
      'sacombank',
      'vib',
      'shb',
      'scb',
      'eximbank',
      'msb',
      'casso',
      'sepay',
      'zalo',
      'shopeepay',
      'vetc',
      'epass',
      'số tiền',
      'so tien',
    ];

    final isBankMsg = bankKeywords.any(
      (keyword) => cleanText.contains(keyword),
    );

    if (!isBankMsg) return null;

    // Biểu thức kiểm tra số tiền chi tiêu (trừ tiền) - hỗ trợ nợ/no và số liền mạch không dấu phân cách
    final expenseRegex = RegExp(
      r'(?:-|trừ|tru|nợ|no)\s*[:=-]?\s*(\d+(?:[.,]\d+)*)\s*(?:vnd\b|đ\b|d\b|đ|d(?=\s|$|[\d.,;!?-]))',
      caseSensitive: false,
    );

    // Biểu thức kiểm tra số tiền thu nhập (cộng tiền) - hỗ trợ có/co và số liền mạch không dấu phân cách
    final incomeRegex = RegExp(
      r'(?:\+|cộng|cong|nhận|nhan|có|co)\s*[:=-]?\s*(\d+(?:[.,]\d+)*)\s*(?:vnd\b|đ\b|d\b|đ|d(?=\s|$|[\d.,;!?-]))',
      caseSensitive: false,
    );

    // Lọc phụ trợ cho ví Momo và các ứng dụng thanh toán
    final momoExpenseRegex = RegExp(
      r'(?:thanh toán|thanh toan|chuyển|chuyen|rút|rut)\s*[:=-]?\s*(\d+(?:[.,]\d+)*)\s*(?:vnd\b|đ\b|d\b|đ|d(?=\s|$|[\d.,;!?-]))',
      caseSensitive: false,
    );
    final momoIncomeRegex = RegExp(
      r'(?:nhận được|nhan duoc|cộng|cong)\s*[:=-]?\s*(\d+(?:[.,]\d+)*)\s*(?:vnd\b|đ\b|d\b|đ|d(?=\s|$|[\d.,;!?-]))',
      caseSensitive: false,
    );

    double? amount;
    bool? isIncome;
    String description = '';

    // Phân tích theo từng dòng (nếu tin nhắn có ký tự xuống dòng)
    if (text.contains('\n')) {
      final lines = text.split('\n');
      for (var line in lines) {
        final cleanLine = line.toLowerCase().trim();

        // 1. Tìm số tiền ở từng dòng
        if (amount == null) {
          var match = expenseRegex.firstMatch(cleanLine);
          if (match != null) {
            amount = _parseAmountString(match.group(1)!);
            isIncome = false;
          } else {
            match = incomeRegex.firstMatch(cleanLine);
            if (match != null) {
              amount = _parseAmountString(match.group(1)!);
              isIncome = true;
            } else {
              match = momoExpenseRegex.firstMatch(cleanLine);
              if (match != null) {
                amount = _parseAmountString(match.group(1)!);
                isIncome = false;
              } else {
                match = momoIncomeRegex.firstMatch(cleanLine);
                if (match != null) {
                  amount = _parseAmountString(match.group(1)!);
                  isIncome = true;
                }
              }
            }
          }
        }

        // 2. Tìm nội dung giao dịch ở dòng tương ứng
        if (description.isEmpty &&
            (cleanLine.contains('nội dung') ||
                cleanLine.contains('noi dung') ||
                cleanLine.contains('nd:'))) {
          final colonIdx = line.indexOf(':');
          if (colonIdx != -1 && colonIdx < line.length - 1) {
            description = line.substring(colonIdx + 1).trim();
          }
        }
      }
    }

    // Phân tích toàn văn nếu phân tích theo dòng không ra số tiền (fallback)
    if (amount == null || isIncome == null) {
      var match = expenseRegex.firstMatch(cleanText);
      if (match != null) {
        amount = _parseAmountString(match.group(1)!);
        isIncome = false;
      } else {
        match = incomeRegex.firstMatch(cleanText);
        if (match != null) {
          amount = _parseAmountString(match.group(1)!);
          isIncome = true;
        } else {
          match = momoExpenseRegex.firstMatch(cleanText);
          if (match != null) {
            amount = _parseAmountString(match.group(1)!);
            isIncome = false;
          } else {
            match = momoIncomeRegex.firstMatch(cleanText);
            if (match != null) {
              amount = _parseAmountString(match.group(1)!);
              isIncome = true;
            }
          }
        }
      }
    }

    // Nếu vẫn chưa nhận diện được dấu +/- nhưng có số tiền kèm dấu cộng/trừ chung chung (tránh khớp biển số xe dạng 30A-999.99)
    if (amount == null || isIncome == null) {
      final genericExpense = RegExp(r'(?<![a-zA-Z0-9])-\s*(\d+(?:[.,]\d+)*)');
      final genericIncome = RegExp(r'(?<![a-zA-Z0-9])\+\s*(\d+(?:[.,]\d+)*)');

      var genMatch = genericExpense.firstMatch(cleanText);
      if (genMatch != null) {
        amount = _parseAmountString(genMatch.group(1)!);
        isIncome = false;
      } else {
        genMatch = genericIncome.firstMatch(cleanText);
        if (genMatch != null) {
          amount = _parseAmountString(genMatch.group(1)!);
          isIncome = true;
        }
      }
    }

    // Nếu không tìm thấy số tiền hoặc số tiền nhỏ hơn hoặc bằng 0 thì loại bỏ (cho phép nhận lãi lẻ dưới 1000đ)
    if (amount == null || isIncome == null || amount <= 0) {
      return null;
    }

    // Trích xuất mô tả toàn văn nếu chưa có ở bước phân tích dòng
    if (description.isEmpty) {
      final descRegex = RegExp(
        r'(?:nội dung giao dịch|nội dung gd|nội dung|noi dung|nd|lý do|ly do|gd)\s*:\s*([^\n.]+)',
        caseSensitive: false,
      );
      final descMatch = descRegex.firstMatch(text);
      if (descMatch != null && descMatch.group(1)!.trim().isNotEmpty) {
        description = descMatch.group(1)!.trim();
      } else {
        description = text;
      }
    }

    // Làm gọn chuỗi mô tả
    if (description.length > 50) {
      description = '${description.substring(0, 47)}...';
    }

    return ParsedTransaction(
      amount: amount,
      isIncome: isIncome,
      description: description,
    );
  }

  static String? extractTransactionTime(String text) {
    // Tìm các chuỗi thời gian phổ biến trong tin nhắn ngân hàng
    // Pattern 1: dd/mm/yyyy hh:mm:ss hoặc dd/mm/yy hh:mm (hỗ trợ cả năm 2 chữ số như MBBank)
    final p1 = RegExp(r'\d{2}[-/]\d{2}[-/]\d{2,4}\s+\d{2}:\d{2}(?::\d{2})?');
    var match = p1.firstMatch(text);
    if (match != null) return match.group(0);

    // Pattern 2: hh:mm:ss dd/mm/yyyy hoặc hh:mm dd/mm/yy (hỗ trợ cả BIDV)
    final p2 = RegExp(r'\d{2}:\d{2}(?::\d{2})?\s+\d{2}[-/]\d{2}[-/]\d{2,4}');
    match = p2.firstMatch(text);
    if (match != null) return match.group(0);

    // Pattern 3: dd/mm hh:mm hoặc dd-mm hh:mm
    final p3 = RegExp(r'\d{2}[-/]\d{2}\s+\d{2}:\d{2}');
    match = p3.firstMatch(text);
    if (match != null) return match.group(0);

    // Pattern 4: hh:mm dd/mm hoặc hh:mm dd-mm
    final p4 = RegExp(r'\d{2}:\d{2}\s+\d{2}[-/]\d{2}');
    match = p4.firstMatch(text);
    if (match != null) return match.group(0);

    return null;
  }

  static double? _parseAmountString(String s) {
    final clean = s.replaceAll('.', '').replaceAll(',', '');
    return double.tryParse(clean);
  }

  static bool _hasBankWordMatch(String text, String alias) {
    if (alias.length <= 3) {
      // Cho phép viết tắt ngắn khớp nếu trước và sau nó không phải là chữ cái (A-Z)
      // Ví dụ: "vcb" khớp trong "vcb007100", nhưng "mb" không khớp trong "vietcombank"
      final pattern = '(?<=^|[^a-zA-Z])${RegExp.escape(alias)}(?=[^a-zA-Z]|\$)';
      return RegExp(pattern, caseSensitive: false).hasMatch(text);
    }
    return text.toLowerCase().contains(alias.toLowerCase());
  }

  static bool _isAccountMatched(String notificationText, String walletAccount) {
    final cleanText = notificationText.toLowerCase();
    final cleanWalletAcc = walletAccount.trim().toLowerCase();
    if (cleanWalletAcc.isEmpty) return false;

    // 1. So khớp chính xác toàn bộ chuỗi
    if (cleanText.contains(cleanWalletAcc)) {
      return true;
    }

    // 2. So khớp dạng mặt nạ có cả đầu và đuôi. Ví dụ: 106...899, 106xxx899, 106***899
    final pattern1 = RegExp(r'(\d{2,})\s*[\.x*]{2,}\s*(\d{2,})');
    final matches1 = pattern1.allMatches(cleanText);
    for (var m in matches1) {
      final prefix = m.group(1)!;
      final suffix = m.group(2)!;
      if (cleanWalletAcc.startsWith(prefix) && cleanWalletAcc.endsWith(suffix)) {
        return true;
      }
    }

    // 3. So khớp dạng mặt nạ chỉ có đuôi. Ví dụ: ...899, xxx899, ***899
    final pattern2 = RegExp(r'(?:[\.x*]{2,})\s*(\d{3,})');
    final matches2 = pattern2.allMatches(cleanText);
    for (var m in matches2) {
      final suffix = m.group(1)!;
      if (cleanWalletAcc.endsWith(suffix)) {
        return true;
      }
    }

    return false;
  }

  static String? findMatchingWalletId({
    required String? packageName,
    required String notificationText,
    required List<Wallet> wallets,
  }) {
    final cleanText = '${packageName ?? ''} $notificationText'.toLowerCase();

    // 0. ƯU TIÊN CAO NHẤT: So khớp theo số tài khoản ngân hàng (hỗ trợ cả dạng che số xxx)
    for (var wallet in wallets) {
      if (wallet.bankAccountNumber.isNotEmpty) {
        if (_isAccountMatched(cleanText, wallet.bankAccountNumber)) {
          return wallet.id;
        }
      }
    }

    // 1. ƯU TIÊN 1: So khớp trực tiếp theo Package Name của ứng dụng nguồn
    if (packageName != null && packageName.isNotEmpty) {
      final cleanPkg = packageName.toLowerCase();
      for (var wallet in wallets) {
        final cleanWalletName = wallet.name.toLowerCase();

        // Khớp trực tiếp tên ví trong package name
        if (_hasBankWordMatch(cleanPkg, cleanWalletName)) {
          return wallet.id;
        }

        // Khớp qua danh mục từ khóa ngân hàng trong package name
        for (var entry in bankKeywords.entries) {
          final aliases = entry.value;
          final isMatchWallet = aliases.any(
            (alias) => _hasBankWordMatch(cleanWalletName, alias),
          );
          if (isMatchWallet) {
            final isMatchPackage = aliases.any(
              (alias) => _hasBankWordMatch(cleanPkg, alias),
            );
            if (isMatchPackage) {
              return wallet.id;
            }
          }
        }
      }
    }

    // 2. ƯU TIÊN 2: So khớp toàn văn nội dung thông báo (chạy khi không khớp package name)
    for (var wallet in wallets) {
      final cleanWalletName = wallet.name.toLowerCase();

      // So khớp trực tiếp tên ví
      if (_hasBankWordMatch(cleanText, cleanWalletName)) {
        return wallet.id;
      }

      for (var entry in bankKeywords.entries) {
        final aliases = entry.value;
        final isMatchNotification = aliases.any(
          (alias) => _hasBankWordMatch(cleanText, alias),
        );
        if (isMatchNotification) {
          final isMatchWallet = aliases.any(
            (alias) => _hasBankWordMatch(cleanWalletName, alias),
          );
          if (isMatchWallet) {
            return wallet.id;
          }
        }
      }
    }
    return null;
  }
}

@pragma('vm:entry-point')
class NotificationHandler {
  static final Set<String> _processedNotificationTxIds = {};
  static final List<({DateTime time, double amount, String description})>
  _recentTransactions = [];

  static bool _isDuplicateTransaction(double amount, String description) {
    final now = DateTime.now();
    // Tăng thời gian lưu vết giao dịch gần đây lên 60 giây để lọc trùng lặp hiệu quả hơn
    _recentTransactions.removeWhere(
      (item) => now.difference(item.time).inSeconds > 60,
    );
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
    _recentTransactions.add((
      time: now,
      amount: amount,
      description: description,
    ));
    return false;
  }

  static void initialize() async {
    if (!Platform.isAndroid) return;
    NotificationsListener.initialize(callbackHandle: onNotificationReceived);

    // Tự động khởi chạy background service nếu cài đặt đang bật
    final settingsBox = await Hive.openBox('settings_box');
    final isEnabled = settingsBox.get(
      'isNotificationReaderEnabled',
      defaultValue: false,
    );
    if (isEnabled) {
      final isRunning = await NotificationsListener.isRunning ?? false;
      if (!isRunning) {
        // Sử dụng foreground: true để duy trì tiến trình chạy ngầm không bị Android ngủ đông/diệt
        await NotificationsListener.startService(
          foreground: true,
          title: 'Lợn Đất',
          description: 'Đang theo dõi thông báo biến động số dư...',
        );
      }
    }
  }

  static void _logNotification({
    required String packageName,
    required String title,
    required String text,
    required String status,
    required String error,
  }) async {
    Box? logBox;
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await Hive.initFlutter();
      logBox = await Hive.openBox('notification_logs_box');
      await logBox.add({
        'timestamp': DateTime.now().toIso8601String(),
        'packageName': packageName,
        'title': title,
        'text': text,
        'status': status,
        'error': error,
      });
      // Giới hạn tối đa 20 dòng nhật ký gần nhất
      while (logBox.length > 20) {
        await logBox.deleteAt(0);
      }
    } catch (e) {
      print('Lỗi ghi log thông báo: $e');
    }
  }

  // Hàm tĩnh chạy ngầm nhận thông báo của Android
  @pragma('vm:entry-point')
  static void onNotificationReceived(NotificationEvent event) async {
    final text = event.text ?? '';
    final title = event.title ?? '';
    final packageName = event.packageName ?? '';
    final fullText = '$title $text';

    ParsedTransaction? parsed;
    String status = 'Không khớp bộ lọc';
    String errorMsg = '';

    try {
      parsed = BankNotificationParser.parse(fullText);
      if (parsed != null) {
        status = 'Thành công';
      }
    } catch (e) {
      status = 'Lỗi phân tích';
      errorMsg = e.toString();
    }

    // Ghi nhật ký vào Hive để người dùng xem chẩn đoán
    _logNotification(
      packageName: packageName,
      title: title,
      text: text,
      status: status,
      error: errorMsg,
    );

    if (parsed == null) return;

    final txTime = BankNotificationParser.extractTransactionTime(fullText);
    final txId = txTime != null
        ? 'tx_auto_${packageName}_${parsed.amount}_${parsed.isIncome}_${txTime.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}'
        : 'tx_auto_${event.uniqueId ?? "${packageName}_${parsed.amount}_${parsed.isIncome}_${event.timestamp}"}';
    if (_processedNotificationTxIds.contains(txId) ||
        _isDuplicateTransaction(parsed.amount, parsed.description)) {
      return;
    }
    _processedNotificationTxIds.add(txId);

    Box? settingsBox;
    Box? txBox;
    Box? walletBox;
    Box? catBox;
    try {
      // 1. Kiểm tra xem ứng dụng chính (UI Isolate) có đang chạy không
      final SendPort? uiSendPort = IsolateNameServer.lookupPortByName(
        '_bank_notification_port_',
      );
      if (uiSendPort != null) {
        // Gửi dữ liệu về ứng dụng chính để ghi chép và cập nhật UI ngay lập tức
        uiSendPort.send({
          'txId': txId,
          'uniqueId': event.uniqueId,
          'amount': parsed.amount,
          'isIncome': parsed.isIncome,
          'description': parsed.description,
          'fullText': fullText,
          'packageName': packageName,
        });
        return; // Đã gửi đi thành công, không cần tự ghi ở background để tránh lock file
      }

      // 2. Nếu app không chạy (chỉ có background service chạy ngầm), tự ghi vào Hive
      WidgetsFlutterBinding.ensureInitialized();
      await Hive.initFlutter();

      settingsBox = await Hive.openBox('settings_box');
      final isEnabled = settingsBox.get(
        'isNotificationReaderEnabled',
        defaultValue: false,
      );
      if (!isEnabled) {
        return;
      }

      final defaultWalletId = settingsBox.get(
        'notificationReaderWalletId',
        defaultValue: '',
      );

      txBox = await Hive.openBox('transactions_box');
      walletBox = await Hive.openBox('wallets_box');

      List<Wallet> wallets = [];
      for (var item in walletBox.values) {
        wallets.add(Wallet.fromMap(item as Map));
      }

      String? targetWalletId = BankNotificationParser.findMatchingWalletId(
        packageName: packageName,
        notificationText: fullText,
        wallets: wallets,
      );
      targetWalletId ??= defaultWalletId.isNotEmpty ? defaultWalletId : null;

      if (targetWalletId == null && wallets.isNotEmpty) {
        targetWalletId = wallets.first.id;
      }

      if (targetWalletId == null) {
        return;
      }

      dynamic walletKey;
      Wallet? wallet;
      for (var k in walletBox.keys) {
        final item = walletBox.get(k);
        if (item == null) continue;
        final w = Wallet.fromMap(item as Map);
        if (w.id == targetWalletId) {
          walletKey = k;
          wallet = w;
          break;
        }
      }

      if (wallet == null) {
        return;
      }

      // 1. Tạo giao dịch mới tự động
      if (txBox.containsKey(txId)) {
        // Đã tồn tại giao dịch này (tránh lặp lại khi nhận thông báo trùng)
        return;
      }

      // Mở box lấy danh sách nhóm của người dùng để phân loại tự động
      catBox = await Hive.openBox('categories_box');
      final rawCats = catBox.get('category_models');
      List<CategoryModel> categories = [];
      if (rawCats != null) {
        categories = (rawCats as List)
            .map((e) => CategoryModel.fromMap(e as Map))
            .toList();
      }
      await catBox.close();
      catBox = null;

      // Phân loại nhóm tự động bằng AI / Từ khóa
      final String categoryName = await CategoryClassifier.classifyWithAi(
        description: parsed.description,
        isIncome: parsed.isIncome,
        categories: categories,
      );

      final deviceName =
          settingsBox.get('device_user_name', defaultValue: 'Chưa rõ')
              as String;
      final newTx = Transaction(
        id: txId,
        title: '[Tự động] ${parsed.description}',
        amount: parsed.amount,
        date: DateTime.now(),
        isIncome: parsed.isIncome,
        category: categoryName,
        walletId: targetWalletId,
        deviceName: deviceName,
      );

      // 2. Thay đổi số dư ví tương ứng
      wallet.balance += parsed.isIncome ? parsed.amount : -parsed.amount;

      // 3. Lưu lại vào Hive
      await txBox.put(newTx.id, newTx.toMap());
      await walletBox.put(walletKey, wallet.toMap());

      // 4. Bắn thông báo đẩy xác nhận ghi chép tự động thành công
      showLocalNotification(
        amount: parsed.amount,
        isIncome: parsed.isIncome,
        description: parsed.description,
        walletName: wallet.name,
      );
    } catch (e) {
      _showErrorLocalNotification(e.toString());
      // Cập nhật trạng thái lỗi vào log
      _logNotification(
        packageName: packageName,
        title: title,
        text: text,
        status: 'Lỗi ghi Hive',
        error: e.toString(),
      );
    }
  }

  static void _showErrorLocalNotification(String error) async {
    final localNotifications = FlutterLocalNotificationsPlugin();
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    await localNotifications.initialize(initializationSettings);

    final androidDetails = AndroidNotificationDetails(
      'auto_billing_error_channel',
      'Lỗi ghi chép tự động',
      channelDescription: 'Thông báo lỗi khi tiến trình chạy ngầm gặp sự cố',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    final details = NotificationDetails(android: androidDetails);

    await localNotifications.show(
      889,
      'Lỗi ghi chép tự động ⚠️',
      'Chi tiết lỗi: $error',
      details,
    );
  }

  static void showLocalNotification({
    required double amount,
    required bool isIncome,
    required String description,
    required String walletName,
  }) async {
    final localNotifications = FlutterLocalNotificationsPlugin();
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    await localNotifications.initialize(initializationSettings);

    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final moneyStr = '${isIncome ? "+" : "-"}${currencyFormat.format(amount)}';

    final androidDetails = AndroidNotificationDetails(
      'auto_billing_channel',
      'Ghi chép tự động',
      channelDescription:
          'Thông báo khi ứng dụng tự động đọc tin nhắn ngân hàng và ghi chép thu chi',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    final details = NotificationDetails(android: androidDetails);

    await localNotifications.show(
      888, // ID thông báo duy nhất
      'Ghi chép tự động thành công! 📝',
      'Đã ghi nhận $moneyStr vào ví "$walletName"',
      details,
    );
  }
}
