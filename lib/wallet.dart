class Wallet {
  final String id;
  final String name;
  final double initialAmount;
  final int iconCode;
  final String type;
  double balance;
  
  // Các trường phục vụ đồng bộ ngân hàng
  final String bankProvider; // 'none', 'sepay', 'casso'
  final String bankAccountNumber;
  final String apiKey;
  final bool excludeFromReport;
  final bool isPrivate;

  Wallet({
    required this.id,
    required this.name,
    required this.initialAmount,
    required this.iconCode,
    this.type = 'basic',
    double? balance,
    this.bankProvider = 'none',
    this.bankAccountNumber = '',
    this.apiKey = '',
    this.excludeFromReport = false,
    this.isPrivate = false,
  }) : balance = balance ?? initialAmount;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'initialAmount': initialAmount,
      'iconCode': iconCode,
      'type': type,
      'balance': balance,
      'bankProvider': bankProvider,
      'bankAccountNumber': bankAccountNumber,
      'apiKey': apiKey,
      'excludeFromReport': excludeFromReport,
      'isPrivate': isPrivate,
    };
  }

  factory Wallet.fromMap(Map<dynamic, dynamic> map) {
    return Wallet(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      initialAmount: (map['initialAmount'] as num).toDouble(),
      iconCode: map['iconCode'] ?? 0xe041,
      type: map['type'] ?? 'basic',
      balance: map['balance'] != null
          ? (map['balance'] as num).toDouble()
          : (map['initialAmount'] as num).toDouble(),
      bankProvider: map['bankProvider'] ?? 'none',
      bankAccountNumber: map['bankAccountNumber'] ?? '',
      apiKey: map['apiKey'] ?? '',
      excludeFromReport: map['excludeFromReport'] ?? false,
      isPrivate: map['isPrivate'] ?? false,
    );
  }
}
