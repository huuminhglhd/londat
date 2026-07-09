class Transaction {
  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final bool isIncome;
  final String category;
  final String walletId;
  final String deviceName;

  Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.isIncome,
    required this.category,
    required this.walletId,
    required this.deviceName,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'date': date.toIso8601String(),
      'isIncome': isIncome,
      'category': category,
      'walletId': walletId,
      'deviceName': deviceName,
    };
  }

  factory Transaction.fromMap(Map<dynamic, dynamic> map) {
    return Transaction(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] ?? DateTime.now().toIso8601String()),
      isIncome: map['isIncome'] ?? false,
      category: map['category'] ?? '',
      walletId: map['walletId'] ?? 'cash_wallet',
      deviceName: map['deviceName'] ?? 'Thiết bị chưa rõ',
    );
  }
}
