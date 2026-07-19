import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:my_first_app/activity_log_model.dart';

class ActivityLogsScreen extends StatefulWidget {
  const ActivityLogsScreen({super.key});

  @override
  State<ActivityLogsScreen> createState() => _ActivityLogsScreenState();
}

class _ActivityLogsScreenState extends State<ActivityLogsScreen> {
  late Box _logBox;
  List<ActivityLog> _logs = [];

  @override
  void initState() {
    super.initState();
    _logBox = Hive.box('activity_logs_box');
    _loadLogs();
  }

  void _loadLogs() {
    final List<ActivityLog> temp = [];
    for (var item in _logBox.values) {
      if (item is Map) {
        temp.add(ActivityLog.fromMap(item));
      }
    }
    temp.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    setState(() {
      _logs = temp;
    });
  }

  Future<void> _exportLogsToCSV() async {
    if (_logs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không có nhật ký nào để xuất!')),
      );
      return;
    }

    try {
      List<String> rows = [];
      // Thêm ký tự BOM để Excel không bị lỗi font Tiếng Việt (UTF-8 with BOM)
      rows.add('\uFEFFThời gian,Người dùng,Hành động,Chi tiết');

      for (var log in _logs) {
        final timeStr = DateFormat('dd/MM/yyyy HH:mm:ss').format(log.timestamp);
        final user = log.userName.replaceAll(',', ' ');
        final action = log.action.replaceAll(',', ' ');
        final details = log.details.replaceAll(',', ' ');
        rows.add('$timeStr,$user,$action,$details');
      }

      final csvContent = rows.join('\n');

      final directory = await getTemporaryDirectory();
      final path =
          '${directory.path}/NhatKyHoatDong_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File(path);
      await file.writeAsString(csvContent);

      await Share.shareXFiles([
        XFile(path),
      ], text: 'Nhật ký hoạt động chi tiêu gia đình');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi xuất nhật ký: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _clearLogs() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa nhật ký'),
        content: const Text(
          'Bạn có chắc chắn muốn xóa toàn bộ lịch sử hoạt động không? Hành động này cũng sẽ đồng bộ xóa trên đám mây.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('HỦY'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('XÓA HẾT'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _logBox.clear();
      _loadLogs();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xóa sạch nhật ký hoạt động.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Nhật ký hoạt động'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'Xuất Excel (CSV)',
            onPressed: _exportLogsToCSV,
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: 'Xóa hết',
            onPressed: _clearLogs,
          ),
        ],
      ),
      body: _logs.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history_toggle_off_rounded,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Chưa có hoạt động nào được ghi nhận',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _logs.length,
              itemBuilder: (ctx, index) {
                final log = _logs[index];
                final formattedTime = DateFormat(
                  'dd/MM HH:mm',
                ).format(log.timestamp);

                IconData icon;
                Color iconColor;
                if (log.action.contains('Thêm')) {
                  icon = Icons.add_circle_outline_rounded;
                  iconColor = Colors.green.shade600;
                } else if (log.action.contains('Sửa')) {
                  icon = Icons.edit_note_rounded;
                  iconColor = Colors.orange.shade600;
                } else {
                  icon = Icons.delete_outline_rounded;
                  iconColor = Colors.red.shade600;
                }

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  elevation: 0.5,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: iconColor.withValues(alpha: 0.1),
                      child: Icon(icon, color: iconColor),
                    ),
                    title: Text(
                      log.details,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Thao tác bởi: ${log.userName}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          Text(
                            formattedTime,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
