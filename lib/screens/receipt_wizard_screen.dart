import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../providers.dart';
import 'home_screen.dart';

enum ReceiptCategory { alcohol, other }

class ReceiptWizardScreen extends HookConsumerWidget {
  const ReceiptWizardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alcoholSum = useState<int>(0);
    final otherSum = useState<int>(0);
    final loading = useState<bool>(false);
    final picker = ImagePicker();

    Future<void> scan(ReceiptCategory cat, {bool fromCamera = false}) async {
      try {
        loading.value = true;
        final XFile? xfile = fromCamera
            ? await picker.pickImage(source: ImageSource.camera)
            : await picker.pickImage(source: ImageSource.gallery);

        if (xfile == null) {
          loading.value = false;
          return;
        }

        final int? amount = await _extractAmountFromImage(File(xfile.path));
        if (amount == null) {
          _toast(context, '金額が読み取れませんでした… 手入力で追加入力してください。');
        } else {
          if (cat == ReceiptCategory.alcohol) {
            alcoholSum.value += amount;
          } else {
            otherSum.value += amount;
          }
          _toast(context, '¥${_yen(amount)} を追加しました');
        }
      } finally {
        loading.value = false;
      }
    }

    Future<void> manual(ReceiptCategory cat) async {
      final controller = TextEditingController();
      final res = await showDialog<int>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('金額を入力（円）'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: '例: 12345'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('キャンセル')),
            FilledButton(
              onPressed: () {
                final v = int.tryParse(controller.text.trim());
                if (v == null || v < 0) return;
                Navigator.pop(context, v);
              },
              child: const Text('追加'),
            ),
          ],
        ),
      );
      if (res != null) {
        if (cat == ReceiptCategory.alcohol) {
          alcoholSum.value += res;
        } else {
          otherSum.value += res;
        }
        _toast(context, '¥${_yen(res)} を追加しました');
      }
    }

    void goNext() {
      final total = alcoholSum.value + otherSum.value;
      ref.read(prefillTotalsProvider.notifier).state = PrefillTotals(
        total: total,
        alcohol: alcoholSum.value,
        withAlcohol: alcoholSum.value > 0,
      );
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('レシート取り込み')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _totalsCard(alcoholSum.value, otherSum.value),
              const SizedBox(height: 12),
              const Text('レシートから読み取る', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _bigButton(
                    icon: Icons.local_bar,
                    label: '酒のレシート（ギャラリー）',
                    onTap: () => scan(ReceiptCategory.alcohol, fromCamera: false),
                  ),
                  _bigButton(
                    icon: Icons.local_bar_outlined,
                    label: '酒のレシート（カメラ）',
                    onTap: () => scan(ReceiptCategory.alcohol, fromCamera: true),
                  ),
                  _bigButton(
                    icon: Icons.receipt_long,
                    label: '食・その他（ギャラリー）',
                    onTap: () => scan(ReceiptCategory.other, fromCamera: false),
                  ),
                  _bigButton(
                    icon: Icons.receipt,
                    label: '食・その他（カメラ）',
                    onTap: () => scan(ReceiptCategory.other, fromCamera: true),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('レシートなし → 手入力', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _bigButton(
                    icon: Icons.add,
                    label: '酒代を手入力',
                    onTap: () => manual(ReceiptCategory.alcohol),
                  ),
                  _bigButton(
                    icon: Icons.add_circle_outline,
                    label: '食・その他を手入力',
                    onTap: () => manual(ReceiptCategory.other),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: goNext,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('合計を反映して計算へ'),
              ),
            ],
          ),
          if (loading.value)
            Container(
              color: Colors.black45,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  // ── UIヘルパー ─────────────────────────────

  Widget _bigButton({required IconData icon, required String label, required VoidCallback onTap}) {
    return SizedBox(
      width: 300,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(label, textAlign: TextAlign.center),
        ),
      ),
    );
  }

  Widget _totalsCard(int alc, int other) {
    final total = alc + other;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _chip('酒 合計', alc),
            _chip('その他 合計', other),
            _chip('総額', total),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, int value) {
    return Column(
      children: [
        Text(label),
        const SizedBox(height: 4),
        Text('¥${_yen(value)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

// ── OCR & 金額抽出 ─────────────────────────────

String _yen(int v) => v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

Future<int?> _extractAmountFromImage(File file) async {
  final inputImage = InputImage.fromFile(file);
  final textRecognizer = TextRecognizer(script: TextRecognitionScript.japanese);
  try {
    final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
    final text = recognizedText.text;
    return _extractAmountFromText(text);
  } finally {
    await textRecognizer.close();
  }
}

int? _extractAmountFromText(String text) {
  final lines = text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  final preferKeys = <RegExp>[
    RegExp(r'合\s*計'),
    RegExp(r'総\s*計'),
    RegExp(r'お会計'),
    RegExp(r'ご請求'),
    RegExp(r'小\s*計(?!.*割引)'),
    RegExp(r'Total', caseSensitive: false),
  ];

  int? preferAmount;
  int maxAmount = 0;

  for (final line in lines) {
    final amounts = _findAmounts(line);
    if (amounts.isEmpty) continue;

    // 優先キーワード行
    if (preferKeys.any((k) => k.hasMatch(line))) {
      final m = amounts.reduce((a, b) => a > b ? a : b);
      preferAmount = (preferAmount == null) ? m : (m > preferAmount! ? m : preferAmount);
    }

    // とりあえずの最大値（電話番号や時間は桁で除外されやすい）
    final m2 = amounts.reduce((a, b) => a > b ? a : b);
    if (m2 > maxAmount) maxAmount = m2;
  }

  // 優先が取れればそれ、なければ最大値を返す（最低100円以上）
  final candidate = preferAmount ?? maxAmount;
  if (candidate < 100) return null;
  return candidate;
}

/// 行から金額候補を全部拾う（"12,345円" / "12345" など）
List<int> _findAmounts(String line) {
  final result = <int>[];
  final re = RegExp(r'(?<!\d)(\d{1,3}(?:,\d{3})+|\d{3,})(?:\s*円)?(?!\d)');
  for (final m in re.allMatches(line)) {
    final s = m.group(1)!.replaceAll(',', '');
    final v = int.tryParse(s);
    if (v != null) {
      // 日付や時刻っぽいものをゆるく除外
      if (v <= 31 && RegExp(r'日|月|時').hasMatch(line)) continue;
      result.add(v);
    }
  }
  return result;
}

void _toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}