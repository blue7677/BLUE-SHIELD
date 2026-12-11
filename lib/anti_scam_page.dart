import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'anti_scam_engine.dart';

class AntiScamPage extends StatefulWidget {
  final String? sharedText;

  const AntiScamPage({super.key, this.sharedText});

  @override
  State<AntiScamPage> createState() => _AntiScamPageState();
}

class _AntiScamPageState extends State<AntiScamPage> {
  final controller = TextEditingController();
  ScamResult? result;

  bool _loadText(String value) {
    final input = value.trim();
    if (input.isEmpty || input.length > 10000) {
      return false;
    }

    controller.text = input;
    result = AntiScamEngine.analyze(input);
    return true;
  }

  @override
  void initState() {
    super.initState();
    final shared = widget.sharedText;
    if (shared != null) {
      _loadText(shared);
    }
  }

  Future<void> pasteAndAnalyze() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);

      if (!mounted) return;

      var accepted = false;
      setState(() {
        accepted = _loadText(data?.text ?? '');
      });

      if (!accepted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('剪貼簿沒有文字或內容超過長度限制')));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('無法讀取剪貼簿，請手動貼上')));
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void analyze() {
    final input = controller.text.trim();
    if (input.isEmpty || input.length > 10000) {
      setState(() => result = null);
      return;
    }

    setState(() {
      result = AntiScamEngine.analyze(input);
    });
  }

  @override
  Widget build(BuildContext context) {
    final report = result;
    final color = report == null
        ? Colors.teal
        : report.score >= 60
        ? Colors.red
        : report.score >= 25
        ? Colors.orange
        : Colors.teal;

    return Scaffold(
      appBar: AppBar(title: const Text('BLUE-SHIELD 智慧防詐中心')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Icon(Icons.security, size: 64, color: Colors.teal),
              const SizedBox(height: 16),
              const Text(
                '可疑網址與詐騙訊息檢查',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22),
              ),
              const SizedBox(height: 12),
              const Text('本機規則分析｜不會上傳內容或開啟網址', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              TextField(
                controller: controller,
                maxLines: 6,
                maxLength: 10000,
                onChanged: (_) {
                  if (result != null) {
                    setState(() => result = null);
                  }
                },
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: '貼上可疑網址、簡訊或聊天內容',
                ),
              ),
              OutlinedButton.icon(
                onPressed: pasteAndAnalyze,
                icon: const Icon(Icons.content_paste),
                label: const Text('貼上並分析'),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: analyze,
                icon: const Icon(Icons.search),
                label: const Text('開始安全分析'),
              ),
              TextButton(
                onPressed: () {
                  controller.clear();
                  setState(() => result = null);
                },
                child: const Text('清除內容'),
              ),
              if (report != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.security, color: color, size: 42),
                        Text(
                          report.level,
                          style: TextStyle(
                            color: color,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text('規則風險分數：${report.score}/100'),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: report.score / 100,
                          color: color,
                        ),
                        const SizedBox(height: 16),
                        for (final reason in report.reasons)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text('• $reason'),
                          ),
                        const Divider(),
                        const Text(
                          '請勿提供密碼、驗證碼或任意匯款。'
                          '有疑慮請撥打165反詐騙諮詢專線。',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                '本功能為初步規則分析，分數不是詐騙機率。'
                '未發現風險不代表安全，尚未查詢網站信譽或實際內容。',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
