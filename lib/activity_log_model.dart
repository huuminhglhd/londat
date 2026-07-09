class ActivityLog {
  final String id;
  final String userName; // 'Chồng' hoặc 'Vợ'
  final String action;   // Ví dụ: 'Thêm giao dịch', 'Sửa ví'...
  final String details;  // Chi tiết nội dung thao tác
  final DateTime timestamp;

  ActivityLog({
    required this.id,
    required this.userName,
    required this.action,
    required this.details,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userName': userName,
      'action': action,
      'details': details,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ActivityLog.fromMap(Map<dynamic, dynamic> map) {
    return ActivityLog(
      id: map['id'],
      userName: map['userName'] ?? 'Không rõ',
      action: map['action'] ?? '',
      details: map['details'] ?? '',
      timestamp: map['timestamp'] != null
          ? DateTime.parse(map['timestamp'])
          : DateTime.now(),
    );
  }
}
