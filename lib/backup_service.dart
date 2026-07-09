import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';

class BackupService {
  /// Hàm hỗ trợ chuyển đổi Map có kiểu dữ liệu phức tạp thành Map JSON chuẩn
  static Map<String, dynamic> _convertToJSONFriendlyMap(Map<dynamic, dynamic> map) {
    final result = <String, dynamic>{};
    map.forEach((key, value) {
      final stringKey = key.toString();
      if (value is Map) {
        result[stringKey] = _convertToJSONFriendlyMap(value);
      } else if (value is List) {
        result[stringKey] = value.map((item) {
          if (item is Map) {
            return _convertToJSONFriendlyMap(item);
          }
          return item;
        }).toList();
      } else {
        result[stringKey] = value;
      }
    });
    return result;
  }

  /// Xuất dữ liệu sao lưu ra file JSON và chia sẻ qua Share Sheet
  static Future<bool> exportBackup() async {
    try {
      final transactionsBox = Hive.box('transactions_box');
      final walletsBox = Hive.box('wallets_box');
      final categoriesBox = Hive.box('categories_box');
      final savingsBox = Hive.box('savings_box');
      final settingsBox = Hive.box('settings_box');
      final debtsBox = Hive.box('debts_box');

      final Map<String, dynamic> backupData = {
        'app': 'londat',
        'version': 1,
        'timestamp': DateTime.now().toIso8601String(),
        'data': {
          'transactions': _convertToJSONFriendlyMap(transactionsBox.toMap()),
          'wallets': _convertToJSONFriendlyMap(walletsBox.toMap()),
          'categories': _convertToJSONFriendlyMap(categoriesBox.toMap()),
          'savings': _convertToJSONFriendlyMap(savingsBox.toMap()),
          'settings': _convertToJSONFriendlyMap(settingsBox.toMap()),
          'debts': _convertToJSONFriendlyMap(debtsBox.toMap()),
        }
      };

      final jsonString = jsonEncode(backupData);
      final tempDir = await getTemporaryDirectory();
      
      // Tạo tên tệp tin dạng: londat_backup_YYYYMMDD_HHMMSS.json
      final now = DateTime.now();
      final dateStr = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
      final fileName = 'londat_backup_$dateStr.json';
      
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsString(jsonString);

      // Gọi share sheet của hệ điều hành
      final result = await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Tệp sao lưu dữ liệu ứng dụng Quản lý tài chính Lợn Đất ($dateStr)',
      );
      
      return result.status == ShareResultStatus.success;
    } catch (e) {
      debugPrint('Lỗi xuất sao lưu: $e');
      return false;
    }
  }

  /// Chọn file JSON và khôi phục dữ liệu vào các box Hive
  /// Trả về:
  /// - `true`: Khôi phục thành công
  /// - `false`: Khôi phục thất bại (lỗi định dạng, lỗi file)
  /// - `null`: Người dùng hủy chọn file
  static Future<bool?> importBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.single.path == null) {
        return null; // Người dùng hủy bỏ
      }

      final file = File(result.files.single.path!);
      final content = await file.readAsString();
      
      final Map<String, dynamic> backupData = jsonDecode(content);

      // Kiểm tra tính hợp lệ của tệp sao lưu
      if (backupData['app'] != 'londat' || backupData['data'] == null) {
        return false;
      }

      final data = backupData['data'] as Map<String, dynamic>;
      final transactions = data['transactions'] as Map<String, dynamic>? ?? {};
      final wallets = data['wallets'] as Map<String, dynamic>? ?? {};
      final categories = data['categories'] as Map<String, dynamic>? ?? {};
      final savings = data['savings'] as Map<String, dynamic>? ?? {};
      final settings = data['settings'] as Map<String, dynamic>? ?? {};
      final debts = data['debts'] as Map<String, dynamic>? ?? {};

      // Xóa sạch các box cũ và ghi dữ liệu khôi phục
      final transactionsBox = Hive.box('transactions_box');
      await transactionsBox.clear();
      await transactionsBox.putAll(transactions);

      final walletsBox = Hive.box('wallets_box');
      await walletsBox.clear();
      await walletsBox.putAll(wallets);

      final categoriesBox = Hive.box('categories_box');
      await categoriesBox.clear();
      await categoriesBox.putAll(categories);

      final savingsBox = Hive.box('savings_box');
      await savingsBox.clear();
      await savingsBox.putAll(savings);

      final settingsBox = Hive.box('settings_box');
      await settingsBox.clear();
      await settingsBox.putAll(settings);

      final debtsBox = Hive.box('debts_box');
      await debtsBox.clear();
      await debtsBox.putAll(debts);

      return true;
    } catch (e) {
      debugPrint('Lỗi khôi phục sao lưu: $e');
      return false;
    }
  }
}
