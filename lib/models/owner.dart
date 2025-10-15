class Owner {
  final int id;
  final int userId;
  final String? bankAccountNumber;
  final String? mobileMoneyNumber;
  final int debtCount;

  Owner({
    required this.id,
    required this.userId,
    this.bankAccountNumber,
    this.mobileMoneyNumber,
    required this.debtCount,
  });

  factory Owner.fromJson(Map<String, dynamic> json) {
    return Owner(
      id: json['id'],
      userId: json['user_id'],
      bankAccountNumber: json['bank_account_number'],
      mobileMoneyNumber: json['mobile_money_number'],
      debtCount: json['debt_count'],
    );
  }
}