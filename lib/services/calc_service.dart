import 'dart:math';
import '../models/settle_input.dart';
import '../models/settle_result.dart';

SettleResult calculate(SettleInput input) {
  final int total = max(0, input.total);
  final int alc   = max(0, input.alcoholTotal);
  final int food  = max(0, total - alc);

  final int d = max(0, input.drinkerCount);     // 主催を除く飲酒者
  final int n = max(0, input.nondrinkerCount);  // 主催を除く非飲酒者

  const int hostCount = 1;
  final int others = d + n;
  final int peopleAll = hostCount + others;
  if (peopleAll <= 0) {
    return const SettleResult(
      hostPay: 0, drinkerPay: 0, nondrinkerPay: 0,
      totalOriginal: 0, totalCollected: 0,
    );
  }

  // --- 食費の頭割り（主催＋参加者） ---
  final double baseFoodShare = food / peopleAll;

  // 主催の食費：特典に応じて割引
  double hostFoodShare = baseFoodShare;
  if (!input.hostFreeAlcohol) {
    // 食費割引（段階制）
    hostFoodShare = _hostFoodAfterDiscountTier(
      hostFoodShare: baseFoodShare,
      foodTotal: food,
    );
  }
  // 主催の食費割引分を他参加者へ均等再配分（総食費を維持）
  final double delta = baseFoodShare - hostFoodShare;
  final double othersFoodShare =
      (others > 0) ? (baseFoodShare + (delta > 0 ? delta / others : 0.0))
                   : baseFoodShare;

  // --- アルコール割り勘 ---
  // 主催が飲んだ？ 主催が「酒代無料」なら主催のアルコール負担は0、他の飲酒者で等分。
  // 主催が飲んでいて「酒代無料でない」なら主催も含めて等分。
  double hostAlcShare = 0.0;
  double othersAlcPerDrinker = 0.0;

  if (alc > 0) {
    if (input.hostDrank) {
      if (input.hostFreeAlcohol) {
        // 主催は0、他の飲酒者 d 人で等分
        othersAlcPerDrinker = (d > 0) ? (alc / d) : 0.0;
        hostAlcShare = 0.0;
      } else {
        // 主催も等分に参加（d+1 人）
        final int denom = d + 1;
        final double per = denom > 0 ? alc / denom : 0.0;
        othersAlcPerDrinker = per;
        hostAlcShare = per;
      }
    } else {
      // 主催は飲んでいない → d 人で等分
      othersAlcPerDrinker = (d > 0) ? (alc / d) : 0.0;
      hostAlcShare = 0.0;
    }
  }

  // --- 理論値（小数） ---
  final double hostPayD       = hostFoodShare + hostAlcShare;
  final double drinkerPayD    = othersFoodShare + othersAlcPerDrinker;
  final double nondrinkerPayD = othersFoodShare;

  // --- 100円単位で切り上げ ---
  final int hostPay       = _ceilTo100(hostPayD);
  final int drinkerPay    = _ceilTo100(drinkerPayD);
  final int nondrinkerPay = _ceilTo100(nondrinkerPayD);

  // 集金合計（切り上げ後。原価合計との差は許容）
  final int collected = hostPay * hostCount + drinkerPay * d + nondrinkerPay * n;

  return SettleResult(
    hostPay: max(0, hostPay),
    drinkerPay: max(0, drinkerPay),
    nondrinkerPay: max(0, nondrinkerPay),
    totalOriginal: total,
    totalCollected: collected,
  );
}

/// 主催の食費割引を段階適用（アルコール抜き合計に基づく）
double _hostFoodAfterDiscountTier({
  required double hostFoodShare,
  required int foodTotal,
}) {
  if (foodTotal <= 79999) {
    return 0.0; // 無料
  } else if (foodTotal <= 119999) {
    return hostFoodShare * 0.4; // 60%割引 → 40%負担
  } else {
    final double discount = min(hostFoodShare * 0.4, 7000.0); // 40%割引（上限7,000円）
    return max(0.0, hostFoodShare - discount);
  }
}

/// 100円単位で切り上げ
int _ceilTo100(double v) {
  if (v <= 0) return 0;
  final int asInt = v.ceil();                 // 1円単位で切り上げ
  return ((asInt + 99) ~/ 100) * 100;         // 100円単位で切り上げ
}
