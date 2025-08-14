import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'models/settle_input.dart';
import 'models/settle_result.dart';
import 'services/calc_service.dart';

class PrefillTotals {
  final int total;      // 食+酒
  final int alcohol;    // 酒のみ
  final bool withAlcohol;
  const PrefillTotals({required this.total, required this.alcohol, required this.withAlcohol});
}

final prefillTotalsProvider = StateProvider<PrefillTotals?>((ref) => null);

// 入力値（HomeScreen でセット）
final inputProvider = StateProvider<SettleInput?>((ref) => null);

// 計算結果（入力が null のときは null）
final resultProvider = Provider<SettleResult?>((ref) {
  final input = ref.watch(inputProvider);
  if (input == null) return null;
  return calculate(input);
});
