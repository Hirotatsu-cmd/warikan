import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers.dart';

class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(resultProvider);
    if (result == null) {
      // 入力が無ければ戻す
      Future.microtask(() => Navigator.pop(context));
      return const SizedBox.shrink();
    }

    String yen(int v) => NumberFormat('#,##0').format(v);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/52.jpg'),
            fit: BoxFit.cover,
            opacity: 0.15,
          ),
        ),
        child: Center(
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('計算結果', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    _line('主催', '¥${yen(result.hostPay)}'),
                    const Divider(),
                    _line('飲んだ人（1人あたり）', '¥${yen(result.drinkerPay)}'),
                    _line('飲まない人（1人あたり）', '¥${yen(result.nondrinkerPay)}'),
                    const SizedBox(height: 8),
                    Text(
                      '原価合計: ¥${yen(result.totalOriginal)} / 集金合計: ¥${yen(result.totalCollected)}',
                      style: TextStyle(
                        color: result.totalOriginal == result.totalCollected
                            ? Colors.green
                            : Colors.red,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('戻る'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(String label, String value) {
    return ListTile(
      dense: true,
      title: Text(label),
      trailing: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
    );
  }
}
