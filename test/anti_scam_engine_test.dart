import 'package:flutter_test/flutter_test.dart';
import 'package:blue_shield/anti_scam_engine.dart';

void main() {
  test('Mixed warning and scam request', () {
    expect(
      AntiScamEngine.analyze('不要提供密碼，但請立即提供驗證碼').score,
      greaterThanOrEqualTo(40),
    );
  });

  test('Warning with suspicious URL', () {
    expect(
      AntiScamEngine.analyze('請勿提供密碼 https://line-verify.example').score,
      greaterThanOrEqualTo(35),
    );
  });

  test('Safety reminder regression', () {
    expect(AntiScamEngine.analyze('不要提供密碼').score, 0);
  });

  test('Verification code safety reminder', () {
    expect(AntiScamEngine.analyze('請勿提供驗證碼').score, 0);
  });

  test('Real credential request', () {
    expect(
      AntiScamEngine.analyze('請立即提供密碼及驗證碼').score,
      greaterThanOrEqualTo(40),
    );
  });

  test('Hidden character detection', () {
    expect(AntiScamEngine.analyze('保\u200B證獲利').level, '高風險');
  });

  test('Investment score deduplication', () {
    expect(AntiScamEngine.analyze('保證獲利 穩賺不賠 保證獲利').score, 60);
  });

  test('Brand impersonation warning', () {
    expect(
      AntiScamEngine.analyze('https://line-verify.example').score,
      greaterThanOrEqualTo(35),
    );
  });

  test('Known LINE domain', () {
    expect(AntiScamEngine.analyze('https://line.me').score, 0);
  });

  test('Misleading brand subdomain', () {
    expect(
      AntiScamEngine.analyze('https://line.me.example').score,
      greaterThanOrEqualTo(35),
    );
  });

  test('Fullwidth URL normalization', () {
    expect(
      AntiScamEngine.analyze('ｈｔｔｐｓ：／／bit.ly/example').score,
      greaterThanOrEqualTo(25),
    );
  });

  test('Repeated URL score control', () {
    expect(
      AntiScamEngine.analyze('https://bit.ly/a https://bit.ly/a').score,
      25,
    );
  });

  test('Traditional Chinese bank scam regression', () {
    expect(
      AntiScamEngine.analyze(
        '您的銀行帳戶因安全異常即將凍結，請立即點擊 https://bank-verify.example/login 更新帳號、密碼及簡訊驗證碼，否則將停止帳戶使用。',
      ).level,
      '高風險',
    );
  });

  test('Simplified Chinese bank scam', () {
    expect(AntiScamEngine.analyze('您的银行账户即将冻结，请立即点击链接输入密码和验证码').level, '高風險');
  });

  test('Normal conversation', () {
    expect(AntiScamEngine.analyze('今天晚上一起吃飯').score, 0);
  });

  test('Ordinary security reminder', () {
    expect(AntiScamEngine.analyze('請勿透露您的密碼或簡訊驗證碼').score, 0);
  });

  test('Normal HTTPS address', () {
    expect(AntiScamEngine.analyze('https://example.com').score, 0);
  });

  test('ordinary text', () {
    expect(AntiScamEngine.analyze('你好').score, 0);
  });

  test('investment scam indicators', () {
    expect(AntiScamEngine.analyze('保證獲利，穩賺不賠').level, '高風險');
  });

  test('shortened URL', () {
    expect(
      AntiScamEngine.analyze('https://bit.ly/example').score,
      greaterThanOrEqualTo(25),
    );
  });

  test('misleading URL', () {
    expect(
      AntiScamEngine.analyze('http://bank.example@192.0.2.1').level,
      '高風險',
    );
  });

  test('score limit', () {
    expect(AntiScamEngine.analyze('保證獲利 穩賺不賠 解除分期 安全帳戶').score, 100);
  });
}
