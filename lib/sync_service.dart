import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

class SyncService {
  static final Dio _dio = Dio();
  static bool isSyncing = false;

  /// Kiểm tra xem tính năng đồng bộ có được bật (đã điền đủ cấu hình) hay không
  static bool get isEnabled {
    final settingsBox = Hive.box('settings_box');
    final url = settingsBox.get('supabase_url', defaultValue: '') as String;
    final key = settingsBox.get('supabase_anon_key', defaultValue: '') as String;
    return url.isNotEmpty && key.isNotEmpty;
  }

  /// Lắng nghe các thay đổi trên các Box Hive để tự động đồng bộ lên Supabase
  static void startAutoSyncListener() {
    final tables = {
      'wallets_box': 'wallets',
      'transactions_box': 'transactions',
      'categories_box': 'categories',
      'savings_box': 'savings',
      'debts_box': 'debts',
      'activity_logs_box': 'activity_logs',
    };

    for (var entry in tables.entries) {
      final boxName = entry.key;
      final tableName = entry.value;

      Hive.box(boxName).watch().listen((event) {
        if (isSyncing) return;
        if (!isEnabled) return;

        final id = event.key.toString();
        if (event.deleted) {
          deleteRecord(tableName, id);
        } else {
          if (event.value is Map) {
            uploadRecord(tableName, id, event.value as Map);
          }
        }
      });
    }
  }

  /// Lấy cấu hình headers gửi kèm API Supabase
  static Map<String, String> _getHeaders() {
    final settingsBox = Hive.box('settings_box');
    final key = settingsBox.get('supabase_anon_key', defaultValue: '') as String;
    return {
      'apikey': key,
      'Authorization': 'Bearer $key',
      'Content-Type': 'application/json',
    };
  }

  /// Lấy URL của bảng dữ liệu Supabase
  static String _getTableUrl(String table) {
    final settingsBox = Hive.box('settings_box');
    final url = settingsBox.get('supabase_url', defaultValue: '') as String;
    // Đảm bảo không có dấu gạch chéo dư thừa ở cuối URL
    final cleanUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    return '$cleanUrl/rest/v1/$table';
  }

  /// Chuyển đổi Map có kiểu dữ liệu phức tạp thành Map JSON chuẩn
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

  /// Đẩy bản ghi lên Supabase (Thêm mới hoặc cập nhật nếu đã tồn tại)
  static Future<void> uploadRecord(String table, String id, Map<dynamic, dynamic> data) async {
    if (!isEnabled) return;
    try {
      final url = _getTableUrl(table);
      final jsonFriendly = _convertToJSONFriendlyMap(data);
      
      await _dio.post(
        url,
        data: jsonFriendly,
        options: Options(
          headers: {
            ..._getHeaders(),
            'Prefer': 'resolution=merge-duplicates', // PostgREST upsert syntax
          },
        ),
      );
      debugPrint('Đồng bộ thành công bản ghi $id lên bảng $table');
    } catch (e) {
      debugPrint('Lỗi đồng bộ bản ghi $id lên bảng $table: $e');
    }
  }

  /// Xóa bản ghi trên Supabase
  static Future<void> deleteRecord(String table, String id) async {
    if (!isEnabled) return;
    try {
      final url = _getTableUrl(table);
      await _dio.delete(
        '$url?id=eq.$id',
        options: Options(
          headers: _getHeaders(),
        ),
      );
      debugPrint('Đã xóa bản ghi $id trên bảng $table đám mây');
    } catch (e) {
      debugPrint('Lỗi xóa bản ghi $id trên bảng $table đám mây: $e');
    }
  }

  /// Đồng bộ toàn bộ dữ liệu 2 chiều giữa cục bộ và đám mây
  static Future<bool> syncAll() async {
    if (!isEnabled) return false;
    isSyncing = true;
    try {
      final tables = {
        'wallets': 'wallets_box',
        'transactions': 'transactions_box',
        'categories': 'categories_box',
        'savings': 'savings_box',
        'debts': 'debts_box',
        'activity_logs': 'activity_logs_box',
      };

      for (var entry in tables.entries) {
        final table = entry.key;
        final boxName = entry.value;
        final hiveBox = Hive.box(boxName);

        final url = _getTableUrl(table);
        final headers = _getHeaders();

        // 1. Tải dữ liệu từ cloud về trước để đối chiếu
        final response = await _dio.get(
          url,
          options: Options(headers: headers),
        );
        final cloudList = response.data as List;
        final cloudMap = {for (var item in cloudList) item['id'].toString(): item};

        // 2. So sánh tìm những bản ghi chỉ có dưới local (chưa đẩy lên cloud) và tải lên
        for (var key in hiveBox.keys) {
          final id = key.toString();
          if (!cloudMap.containsKey(id)) {
            final localData = hiveBox.get(key);
            if (localData is Map) {
              final jsonFriendly = _convertToJSONFriendlyMap(localData);
              await _dio.post(
                url,
                data: jsonFriendly,
                options: Options(
                  headers: {
                    ...headers,
                    'Prefer': 'resolution=merge-duplicates',
                  },
                ),
              );
            }
          }
        }

        // 3. Tải lại toàn bộ dữ liệu sau khi đã đẩy bản ghi mới lên
        final finalResponse = await _dio.get(
          url,
          options: Options(headers: headers),
        );
        final finalCloudList = finalResponse.data as List;

        // 4. Cập nhật dữ liệu từ Cloud ghi đè vào Hive cục bộ làm nguồn chân lý
        await hiveBox.clear();
        for (var item in finalCloudList) {
          final id = item['id'].toString();
          await hiveBox.put(id, item);
        }
      }

      debugPrint('Đã hoàn thành đồng bộ toàn bộ dữ liệu đám mây!');
      return true;
    } catch (e) {
      debugPrint('Lỗi đồng bộ toàn bộ dữ liệu đám mây: $e');
      return false;
    } finally {
      isSyncing = false;
    }
  }
}
