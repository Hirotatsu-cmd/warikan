import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:numberpicker/numberpicker.dart';

import '../models/settle_input.dart';
import '../providers.dart';
import 'result_screen.dart';
import 'receipt_wizard_screen.dart';

/// 主催特典の選択肢
/// - freeAlcohol  : 主催の酒代は常に0（飲んでいても無料）
/// - discountFood : 主催の食費を段階割引（〜79,999:無料 / 80,000〜119,999:60%引 / 120,000〜:40%引(上限7,000円)）
enum HostPattern { freeAlcohol, discountFood }

class HomeScreen extends HookConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ── フォーム用ステート ─────────────────────────────────
    final formKey       = useMemoized(() => GlobalKey<FormState>());
    final withAlcohol   = useState<bool>(true);                          // 酒あり/なし
    final hostPattern   = useState<HostPattern>(HostPattern.freeAlcohol); // 主催特典
    final hostDrank     = useState<bool>(false);                         // 主催は飲んだ？

    final totalCtrl     = useTextEditingController();                    // 合計（食+酒）
    final alcoholCtrl   = useTextEditingController();                    // 酒代のみ
    final drinkerCnt    = useState<int>(1);                              // （主催除く）飲酒者
    final nondrinkerCnt = useState<int>(1);                              // （主催除く）非飲酒者
    // ────────────────────────────────────────────────────

    // build() 内のステート定義の下あたりに追加
    final prefill = ref.watch(prefillTotalsProvider);
    useEffect(() {
      if (prefill != null) {
        withAlcohol.value = prefill.withAlcohol;
        totalCtrl.text = prefill.total.toString();
        alcoholCtrl.text = prefill.alcohol.toString();
        // 一度適用したらクリア（再入場で上書きされないように）
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(prefillTotalsProvider.notifier).state = null;
        });
      }
      return null;
    }, [prefill]);


    // 酒あり/なしのセグメント
    const alcoholSegments = <ButtonSegment<bool>>[
      ButtonSegment<bool>(value: true,  label: Text('酒あり')),
      ButtonSegment<bool>(value: false, label: Text('酒なし')),
    ];

    // 主催特典セグメント
    const hostSegments = <ButtonSegment<HostPattern>>[
      ButtonSegment<HostPattern>(
        value: HostPattern.freeAlcohol,
        label: Text('酒代無料'),
      ),
      ButtonSegment<HostPattern>(
        value: HostPattern.discountFood,
        label: Text('食費割引'),
      ),
    ];

    // 酒なしに切り替えたら酒代を0＆主催は飲んでないに強制
    useEffect(() {
      if (!withAlcohol.value) {
        alcoholCtrl.text = '0';
        hostDrank.value = false;
      }
      return null;
    }, [withAlcohol.value]);

    return Scaffold(
      appBar: AppBar(
      title: const Text('割り勘計算機'),
      actions: [
        IconButton(
          icon: const Icon(Icons.receipt_long),
          tooltip: 'レシート取り込み',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReceiptWizardScreen()),
            );
          },
        ),
      ],
    ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/52.jpg'),
            fit: BoxFit.cover,
            opacity: 0.20,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: formKey,
            child: ListView(
              children: [
                // ① 酒あり/なし
                SegmentedButton<bool>(
                  segments: alcoholSegments,
                  selected: {withAlcohol.value},
                  onSelectionChanged: (s) => withAlcohol.value = s.first,
                ),
                const SizedBox(height: 16),

                // ② 合計金額（食+酒）
                TextFormField(
                  controller: totalCtrl,
                  decoration: const InputDecoration(
                    labelText: '合計金額 (円)（食+酒）',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: _numberValidator,
                ),
                const SizedBox(height: 16),

                // ②' 酒代
                if (withAlcohol.value)
                  TextFormField(
                    controller: alcoholCtrl,
                    decoration: const InputDecoration(
                      labelText: '酒代のみ (円)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: _numberValidator,
                  ),
                if (!withAlcohol.value)
                  const Text('※ 酒なしのため、酒代は 0 円として計算します。'),

                const SizedBox(height: 24),

                // ③ 主催特典
                const Text('主催特典を選ぶムー', style: TextStyle(fontSize: 16)),
                SegmentedButton<HostPattern>(
                  segments: hostSegments,
                  selected: {hostPattern.value},
                  onSelectionChanged: (s) => hostPattern.value = s.first,
                ),

                // ③' 主催は飲んだ？
                if (withAlcohol.value) ...[
                  const SizedBox(height: 16),
                  const Text('主催は飲んだ？', style: TextStyle(fontSize: 16)),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment<bool>(value: true,  label: Text('飲んだ')),
                      ButtonSegment<bool>(value: false, label: Text('飲んでない')),
                    ],
                    selected: {hostDrank.value},
                    onSelectionChanged: (s) => hostDrank.value = s.first,
                  ),
                ],

                const SizedBox(height: 24),

                // ④ 人数入力（主催は常に1名として別カウント）
                _numberRow(
                  label: '飲んだ人数（主催除く）',
                  value: drinkerCnt.value,
                  onChanged: (v) => drinkerCnt.value = v,
                ),
                _numberRow(
                  label: '飲まなかった人数（主催除く）',
                  value: nondrinkerCnt.value,
                  onChanged: (v) => nondrinkerCnt.value = v,
                ),

                const SizedBox(height: 32),

                // ⑤ 計算ボタン
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;

                    final total = _parseInt(totalCtrl.text);
                    final alc = withAlcohol.value ? _parseInt(alcoholCtrl.text) : 0;

                    // 追加バリデーション
                    if (alc > total) {
                      _showSnack(context, '「酒代」が「合計金額」を超えています。修正してください。');
                      return;
                    }
                    if (withAlcohol.value &&
                        hostDrank.value &&
                        hostPattern.value == HostPattern.freeAlcohol &&
                        drinkerCnt.value == 0 &&
                        alc > 0) {
                      _showSnack(context, '主催だけが飲んでいて主催は酒代無料 → 酒代の割り付け先がありません。飲酒者を1人以上にするか、主催の特典を変更してください。');
                      return;
                    }

                    // Provider に保存
                    ref.read(inputProvider.notifier).state = SettleInput(
                      withAlcohol     : withAlcohol.value,
                      total           : total,
                      alcoholTotal    : alc,
                      hostFreeAlcohol : hostPattern.value == HostPattern.freeAlcohol,
                      drinkerCount    : drinkerCnt.value,
                      nondrinkerCount : nondrinkerCnt.value,
                      hostDrank       : withAlcohol.value ? hostDrank.value : false,
                    );

                    // 結果画面へ
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ResultScreen()),
                    );
                  },
                  child: const Text('計算するゲー'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── ヘルパー ─────────────────────────────────────

  String? _numberValidator(String? v) =>
      (v == null || v.isEmpty || int.tryParse(v) == null) ? '数値を入力' : null;

  int _parseInt(String? v) => int.tryParse((v ?? '').replaceAll(',', '')) ?? 0;

  void _showSnack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  /// ラベルと NumberPicker を横並び（幅揃え）
  Widget _numberRow({
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      children: [
        Expanded(flex: 2, child: Text(label)),
        Expanded(
          flex: 3,
          child: NumberPicker(
            minValue: 0,
            maxValue: 99,
            value: value,
            onChanged: onChanged,
            axis: Axis.horizontal,
            haptics: true,
          ),
        ),
      ],
    );
  }
}
