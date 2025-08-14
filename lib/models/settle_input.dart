class SettleInput {
  final bool withAlcohol;       // 酒ありイベント？
  final int total;              // 合計（食+酒）
  final int alcoholTotal;       // 酒代のみ
  final bool hostFreeAlcohol;   // 主催特典：true=主催の酒代無料, false=主催は食費割引（段階制）
  final int drinkerCount;       // （主催除く）飲酒者人数
  final int nondrinkerCount;    // （主催除く）非飲酒者人数
  final bool hostDrank;         // ★追加：主催が飲んだ？

  const SettleInput({
    required this.withAlcohol,
    required this.total,
    required this.alcoholTotal,
    required this.hostFreeAlcohol,
    required this.drinkerCount,
    required this.nondrinkerCount,
    required this.hostDrank,    // ★
  });

  int get totalPeople => 1 + drinkerCount + nondrinkerCount; // 主催を含む
}
