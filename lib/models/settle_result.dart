class SettleResult {
  final int hostPay;         // 主催（1名あたり=本人）
  final int drinkerPay;      // 飲んだ人（1名あたり）
  final int nondrinkerPay;   // 飲まない人（1名あたり）
  final int totalOriginal;   // 入力の合計金額
  final int totalCollected;  // この料金設定で実際に集まる合計

  const SettleResult({
    required this.hostPay,
    required this.drinkerPay,
    required this.nondrinkerPay,
    required this.totalOriginal,
    required this.totalCollected,
  });

  String shareText({
    required int drinkerCount,
    required int nondrinkerCount,
  }) {
    return [
      '主催: ¥$hostPay',
      '飲んだ人(${drinkerCount}人): ¥$drinkerPay',
      '飲まない人(${nondrinkerCount}人): ¥$nondrinkerPay',
    ].join('\n');
  }
}
