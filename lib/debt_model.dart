class Debt {
  final String id;
  final String name; // Tên đối tác (chủ nợ hoặc người vay)
  final double amount; // Số tiền nợ
  final String type; // 'lending' (cho vay - phải thu), 'borrowing' (đi vay - phải trả)
  final DateTime date; // Ngày tạo khoản nợ
  final DateTime? dueDate; // Hạn trả nợ
  final bool isPaid; // Trạng thái đã trả hay chưa
  final String notes; // Ghi chú thêm

  Debt({
    required this.id,
    required this.name,
    required this.amount,
    required this.type,
    required this.date,
    this.dueDate,
    this.isPaid = false,
    this.notes = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'amount': amount,
      'type': type,
      'date': date.toIso8601String(),
      'dueDate': dueDate?.toIso8601String(),
      'isPaid': isPaid,
      'notes': notes,
    };
  }

  factory Debt.fromMap(Map<dynamic, dynamic> map) {
    return Debt(
      id: map['id'],
      name: map['name'],
      amount: (map['amount'] as num).toDouble(),
      type: map['type'],
      date: DateTime.parse(map['date']),
      dueDate: map['dueDate'] != null ? DateTime.parse(map['dueDate']) : null,
      isPaid: map['isPaid'] ?? false,
      notes: map['notes'] ?? '',
    );
  }
}
