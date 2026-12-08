
import 'package:flutter/material.dart';
import 'package:cloudflare_turnstile/cloudflare_turnstile.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final phoneController = TextEditingController();
  final codeController = TextEditingController();
  final idController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  final turnstileController = TurnstileController();
  String? captchaToken;
  bool obscurePassword = true;
  bool obscureConfirm = true;

  @override
  void dispose() {
    turnstileController.dispose();
    phoneController.dispose();
    codeController.dispose();
    idController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> sendCode() async {
    if (captchaToken == null || captchaToken!.isEmpty) {
      showMessage('請先完成真人安全驗證');
      return;
    }

    if (phoneController.text.trim().isEmpty) {
      showMessage('請先輸入手機門號');
      return;
    }
    setState(() {
      captchaToken = null;
    });

    showMessage('真人驗證成功，正式簡訊服務尚未啟用');

    if (!mounted) return;

    try {
      await turnstileController.refreshToken();
    } catch (_) {
      if (!mounted) return;
      showMessage('驗證更新失敗，請重新開啟註冊頁面');
    }
  }

  void register() {
    if (phoneController.text.trim().isEmpty ||
        codeController.text.trim().isEmpty ||
        idController.text.trim().isEmpty ||
        passwordController.text.isEmpty ||
        confirmController.text.isEmpty) {
      showMessage('請完整填寫所有欄位');
      return;
    }

    if (passwordController.text.length < 8) {
      showMessage('密碼至少需要 8 個字元');
      return;
    }

    if (passwordController.text != confirmController.text) {
      showMessage('兩次輸入的密碼不一致');
      return;
    }

    showMessage('註冊介面測試完成，尚未建立真正帳號');
  }

  Widget buildField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool obscure = false,
    Widget? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscure,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon),
            suffixIcon: suffix,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('建立 BLUE-SHIELD 帳號'),
        backgroundColor: const Color(0xFF12334B),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.shield_moon,
                    size: 66,
                    color: Color(0xFF087EAA),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '加入 BLUE-SHIELD',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF12334B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '建立你的安全通訊帳號',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.blueGrey),
                  ),
                  const SizedBox(height: 30),

                  buildField(
                    label: '手機門號',
                    hint: '請輸入手機號碼',
                    icon: Icons.phone_iphone,
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 18),

                  const Text(
                    '簡訊驗證碼',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: codeController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: '輸入驗證碼',
                            prefixIcon: const Icon(Icons.verified_user),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: sendCode,
                        child: const Text('取得驗證碼'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  buildField(
                    label: 'BLUE-SHIELD ID',
                    hint: '設定專屬 ID，例如 blue2026',
                    icon: Icons.alternate_email,
                    controller: idController,
                  ),
                  const SizedBox(height: 18),

                  buildField(
                    label: '設定密碼',
                    hint: '至少 8 個字元',
                    icon: Icons.lock_outline,
                    controller: passwordController,
                    obscure: obscurePassword,
                    suffix: IconButton(
                      icon: Icon(obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () {
                        setState(() {
                          obscurePassword = !obscurePassword;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 18),

                  buildField(
                    label: '確認密碼',
                    hint: '再次輸入密碼',
                    icon: Icons.lock,
                    controller: confirmController,
                    obscure: obscureConfirm,
                    suffix: IconButton(
                      icon: Icon(obscureConfirm
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () {
                        setState(() {
                          obscureConfirm = !obscureConfirm;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('真人安全驗證'),
                  const SizedBox(height: 12),
                  CloudflareTurnstile(
                    controller: turnstileController,
                    siteKey: '0x4AAAAAAGljxqhrjwnCBRch',
                    onError: (error) {
                      if (!mounted) return;
                      setState(() {
                        captchaToken = null;
                      });
                    },
                    onTokenExpired: () {
                      if (!mounted) return;
                      setState(() {
                        captchaToken = null;
                      });
                    },
                    onTokenReceived: (token) {
                      if (!mounted) return;
                      setState(() {
                        captchaToken = token;
                      });
                    },
                  ),
                  const SizedBox(height: 28),

                  FilledButton(
                    onPressed: register,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      backgroundColor: const Color(0xFF087EAA),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      '建立 BLUE-SHIELD 帳號',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '手機驗證及帳號建立功能將於後續接入安全後端。',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
