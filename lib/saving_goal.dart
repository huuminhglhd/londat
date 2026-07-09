class SavingGoal {
  final String id;
  final String name;
  final double targetAmount;
  double currentAmount;
  final DateTime? deadline;
  final String walletId;
  final int iconCode;

  SavingGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    this.currentAmount = 0.0,
    this.deadline,
    required this.walletId,
    required this.iconCode,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'deadline': deadline?.toIso8601String(),
      'walletId': walletId,
      'iconCode': iconCode,
    };
  }

  factory SavingGoal.fromMap(Map<dynamic, dynamic> map) {
    return SavingGoal(
      id: map['id'],
      name: map['name'],
      targetAmount: (map['targetAmount'] as num).toDouble(),
      currentAmount: (map['currentAmount'] as num).toDouble(),
      deadline: map['deadline'] != null ? DateTime.parse(map['deadline']) : null,
      walletId: map['walletId'] ?? '',
      iconCode: map['iconCode'] ?? 0xe53f, // Mặc định là Icons.savings
    );
  }
}
