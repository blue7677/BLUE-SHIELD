class ScamResult {
  final int score;
  final List<String> reasons;

  const ScamResult(this.score, this.reasons);

  String get level {
    if (score >= 60) return '高風險';
    if (score >= 25) return '中風險';
    return '低風險特徵';
  }
}

class AntiScamEngine {
  static ScamResult analyze(String input) {
    final normalized = String.fromCharCodes(
      input.runes.map((c) {
        if (c >= 0xFF01 && c <= 0xFF5E) {
          return c - 0xFEE0;
        }
        if (c == 0x3000) return 0x20;
        return c;
      }),
    ).replaceAll(RegExp(r'[\u200B-\u200D\u2060\uFEFF]'), '');

    final text = normalized.toLowerCase().replaceAll(
      RegExp(
        r'(請勿|请勿|不要|切勿|勿|禁止|不得)\s*(提供|輸入|输入|透露|告知|傳送|发送)\s*(您的|你的)?\s*(密碼|密码|簡訊驗證碼|短信验证码|驗證碼|验证码|otp)',
      ),
      '。',
    );

    final reasons = <String>[];

    var score = 0;
    final categoryScores = <String, int>{};

    void flag(int points, String reason) {
      final categories = <String, List<String>>{
        'credentials': ['提供驗證碼', '提供密碼', '要求提供密碼或驗證碼'],
        'account': ['帳號凍結', '帳戶異常或凍結警告'],
        'investment': ['保證獲利', '穩賺不賠', '宣稱保證投資獲利'],
        'delivery': ['補繳運費', '包裹異常', '可疑物流或包裹付款通知'],
        'urgent': ['立即轉帳', '要求緊急操作或付款'],
      };

      var category = reason;

      for (final entry in categories.entries) {
        if (entry.value.any((v) => reason.contains(v))) {
          category = entry.key;
          break;
        }
      }

      final previous = categoryScores[category] ?? 0;

      if (points > previous) {
        score += points - previous;
        categoryScores[category] = points;
      }

      if (!reasons.contains(reason)) {
        reasons.add(reason);
      }
    }

    final rules = <String, int>{
      '保證獲利': 60,
      '穩賺不賠': 60,
      '解除分期': 40,
      '安全帳戶': 40,
      '監管帳戶': 40,
      '提供驗證碼': 35,
      '提供密碼': 35,
      '操作atm': 35,
      '先匯款': 30,
      '保證金': 25,
      '限時領取': 20,
      '帳號凍結': 25,
      '補繳運費': 25,
      '包裹異常': 20,
      '立即轉帳': 35,
      '不要告訴任何人': 30,
    };

    for (final entry in rules.entries) {
      if (text.contains(entry.key)) {
        flag(entry.value, '發現可疑用語：${entry.key}');
      }
    }

    final contextRulesV04 = <String, int>{
      r'(帳戶|账户|帳號|账号).{0,12}(凍結|冻结|停用|異常|异常)': 30,
      r'(立即|馬上|马上|限時|限时|儘速|尽快).{0,12}(點擊|点击|登入|登录|更新|驗證|验证|匯款|汇款)': 25,
      r'(提供|輸入|输入|更新|提交|傳送|发送|告知).{0,30}(密碼|密码|驗證碼|验证码|otp)': 40,
      r'(否則|否则).{0,20}(停止|停用|凍結|冻结|限制)': 20,
      r'(保證獲利|保证获利|稳赚不赔|穩賺不賠|保證收益|保证收益)': 60,
      r'(投資|投资|股票|虛擬貨幣|虚拟货币).{0,20}(高報酬|高回报|翻倍|內線|内幕)': 35,
      r'(包裹|物流|快遞|快递).{0,20}(補繳|补缴|付款|異常|异常)': 25,
      r'(貸款|贷款|借款).{0,20}(保證金|保证金|手續費|手续费)': 35,
      r'(警察|檢察官|检察官|法院).{0,30}(匯款|汇款|監管帳戶|监管账户)': 40,
      r'(交友|戀愛|恋爱|網戀|网恋).{0,30}(匯款|汇款|投資|投资)': 30,
    };

    final contextLabels = <String, String>{
      r'(帳戶|账户|帳號|账号).{0,12}(凍結|冻结|停用|異常|异常)': '帳戶異常或凍結警告',
      r'(立即|馬上|马上|限時|限时|儘速|尽快).{0,12}(點擊|点击|登入|登录|更新|驗證|验证|匯款|汇款)': '要求緊急操作或付款',
      r'(提供|輸入|输入|更新|提交|傳送|发送|告知).{0,30}(密碼|密码|驗證碼|验证码|otp)': '要求提供密碼或驗證碼',
      r'(否則|否则).{0,20}(停止|停用|凍結|冻结|限制)': '以停止服務施加壓力',
      r'(保證獲利|保证获利|稳赚不赔|穩賺不賠|保證收益|保证收益)': '宣稱保證投資獲利',
      r'(投資|投资|股票|虛擬貨幣|虚拟货币).{0,20}(高報酬|高回报|翻倍|內線|内幕)': '可疑高報酬投資邀約',
      r'(包裹|物流|快遞|快递).{0,20}(補繳|补缴|付款|異常|异常)': '可疑物流或包裹付款通知',
      r'(貸款|贷款|借款).{0,20}(保證金|保证金|手續費|手续费)': '貸款前要求支付費用',
      r'(警察|檢察官|检察官|法院).{0,30}(匯款|汇款|監管帳戶|监管账户)': '疑似假冒司法機關要求匯款',
      r'(交友|戀愛|恋爱|網戀|网恋).{0,30}(匯款|汇款|投資|投资)': '交友或感情相關金錢要求',
    };

    for (final entry in contextRulesV04.entries) {
      if (RegExp(entry.key, caseSensitive: false).hasMatch(text)) {
        flag(entry.value, contextLabels[entry.key]!);
      }
    }

    final urls = RegExp(
      r'https?://[^\s<>"，。！？]+',
      caseSensitive: false,
    ).allMatches(normalized);

    final seen = <String>{};

    for (final match in urls) {
      final raw = match.group(0)!;
      if (!seen.add(raw)) continue;

      final uri = Uri.tryParse(raw);

      if (uri == null || uri.host.isEmpty) {
        flag(30, '網址格式異常');
        continue;
      }

      final host = uri.host.toLowerCase();

      final brands = <String, List<String>>{
        'line': ['line.me', 'line.biz', 'linecorp.com'],
        'postgov': ['post.gov.tw'],
        'taipower': ['taipower.com.tw'],
      };

      final cleanHost = host.replaceFirst(RegExp(r'\.$'), '');

      for (final brand in brands.entries) {
        final official = brand.value.any(
          (domain) => cleanHost == domain || cleanHost.endsWith('.$domain'),
        );

        final suspicious = cleanHost
            .split('.')
            .any(
              (label) =>
                  label == brand.key ||
                  label.startsWith('${brand.key}-') ||
                  label.endsWith('-${brand.key}'),
            );

        if (suspicious && !official) {
          flag(35, '網域含品牌名稱，請確認是否為官方網站');
        }
      }

      if (RegExp(r'[^\x00-\x7F]').hasMatch(host)) {
        flag(25, '網域含非 ASCII 字元，需確認是否仿冒');
      }

      if (raw.contains('\\')) {
        flag(30, '網址含有可能造成解析差異的反斜線');
      }

      if (uri.scheme.toLowerCase() == 'http') {
        flag(20, '網址未使用 HTTPS');
      }

      if (uri.userInfo.isNotEmpty) {
        flag(40, '網址含有可能誤導的帳號資訊');
      }

      if (host.contains('xn--')) {
        flag(25, '國際化網域，需確認是否仿冒');
      }

      if (RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(host) ||
          host.contains(':')) {
        flag(25, '網址直接使用 IP 位址');
      }

      if (['bit.ly', 'tinyurl.com', 't.co', 'reurl.cc'].contains(host)) {
        flag(25, '縮短網址隱藏實際目的地');
      }

      if (host.split('.').length >= 5) {
        flag(15, '網域層級較多，請確認真正主網域');
      }

      if (raw.length > 200) {
        flag(15, '網址過長，需提高警覺');
      }
    }

    if (reasons.isEmpty) {
      reasons.add('目前未發現已知規則中的明顯風險特徵');
    }

    return ScamResult(score.clamp(0, 100).toInt(), List.unmodifiable(reasons));
  }
}
