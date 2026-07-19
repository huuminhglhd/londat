import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;

import 'dart:io';
import 'package:my_first_app/lock_screen.dart';
import 'package:my_first_app/notification_handler.dart';
import 'package:my_first_app/sync_service.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('transactions_box');
  await Hive.openBox('wallets_box'); // Mở thêm hộp lưu trữ các Ví
  final settingsBox = await Hive.openBox('settings_box'); // Khởi tạo hộp lưu trữ cài đặt Dark Mode
  await settingsBox.put('is_admin_mode', false); // Tự động reset về chế độ người dùng khi khởi chạy ứng dụng
  await Hive.openBox('categories_box'); // Khởi tạo hộp lưu trữ danh mục
  await Hive.openBox('savings_box'); // Khởi tạo hộp lưu trữ mục tiêu heo đất
  await Hive.openBox('debts_box'); // Khởi tạo hộp lưu trữ sổ nợ
  await Hive.openBox('activity_logs_box'); // Khởi tạo hộp lưu trữ nhật ký hoạt động

  // Bắt đầu lắng nghe thay đổi để tự động đồng bộ đám mây
  SyncService.startAutoSyncListener();

  if (Platform.isAndroid) {
    NotificationHandler.initialize();
  }

  // Khởi tạo múi giờ và thông báo
  tz.initializeTimeZones();
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: Hive.box(
        'settings_box',
      ).listenable(keys: ['isDarkMode']),
      builder: (context, box, child) {
        final isDarkMode = box.get('isDarkMode', defaultValue: false);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Lợn Đất',
          themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.teal,
              primary: Colors.teal.shade700,
            ),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.teal,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          home: const LockScreen(),
        );
      },
    );
  }
}
