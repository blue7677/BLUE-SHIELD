import 'anti_scam_page.dart';
import 'communication_page.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cloudflare_turnstile/cloudflare_turnstile.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  final code = TextEditingController();
  final shieldId = TextEditingController();

  final captcha = TurnstileController();
  final client = Supabase.instance.client;

  String? token;
  String? pendingEmail;
  bool busy = false;
  bool registering = false;
  bool awaitingCode = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirm.dispose();
    code.dispose();
    shieldId.dispose();
    captcha.dispose();
    super.dispose();
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> authenticate() async {
    if (busy) return;

    final address = email.text.trim().toLowerCase();
    final secret = password.text;

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)) {
      message('請輸入有效電子郵件');
      return;
    }

    if (secret.isEmpty || (registering && secret.length < 12)) {
      message('註冊密碼至少需要 12 個字元');
      return;
    }

    if (registering && secret != confirm.text) {
      message('兩次密碼不一致');
      return;
    }

    final currentToken = token;

    if (currentToken == null || currentToken.isEmpty) {
      message('請先完成真人驗證');
      return;
    }

    setState(() {
      busy = true;
      token = null;
    });

    try {
      if (registering) {
        final response = await client.auth.signUp(
          email: address,
          password: secret,
          captchaToken: currentToken,
        );

        if (!mounted) return;

        if (response.session == null) {
          setState(() {
            pendingEmail = address;
            awaitingCode = true;
          });

          message('請查看電子郵件驗證通知');
        }
      } else {
        await client.auth.signInWithPassword(
          email: address,
          password: secret,
          captchaToken: currentToken,
        );
      }
    } on AuthException {
      message('驗證未完成，請確認資料或稍後再試');
    } catch (_) {
      message('連線失敗，請稍後再試');
    } finally {
      password.clear();
      confirm.clear();

      if (mounted) {
        setState(() => busy = false);

        try {
          await captcha.refreshToken();
        } catch (_) {
          if (mounted) {
            setState(() => token = null);
          }
        }
      }
    }
  }

  Future<void> verifyEmail() async {
    if (busy || pendingEmail == null) return;

    final value = code.text.trim();

    if (!RegExp(r'^[0-9]{6,8}$').hasMatch(value)) {
      message('請輸入電子郵件驗證碼');
      return;
    }

    setState(() => busy = true);

    try {
      await client.auth.verifyOTP(
        email: pendingEmail!,
        token: value,
        type: OtpType.signup,
      );

      code.clear();

      if (mounted) {
        setState(() => awaitingCode = false);
      }
    } catch (_) {
      message('驗證失敗，請確認驗證碼及有效期限');
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Widget field(
    String label,
    TextEditingController controller, {
    bool secret = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        enabled: !busy,
        obscureText: secret,
        autocorrect: !secret,
        enableSuggestions: !secret,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                    size: 76,
                    color: Color(0xFF087EAA),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'BLUE-SHIELD',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF12334B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('v0.2.0 帳號開發測試版', textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  if (awaitingCode) ...[
                    const Text('請完成電子郵件驗證'),
                    const SizedBox(height: 16),
                    field('電子郵件驗證碼', code, keyboard: TextInputType.number),
                    FilledButton(
                      onPressed: busy ? null : verifyEmail,
                      child: const Text('確認驗證碼'),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () {
                              setState(() {
                                awaitingCode = false;
                                registering = false;
                                pendingEmail = null;
                                token = null;
                              });
                            },
                      child: const Text('返回登入'),
                    ),
                  ] else ...[
                    field('電子郵件', email, keyboard: TextInputType.emailAddress),
                    field('密碼', password, secret: true),
                    if (registering) field('確認密碼', confirm, secret: true),
                    const Text('真人安全驗證'),
                    const SizedBox(height: 12),
                    CloudflareTurnstile(
                      controller: captcha,
                      siteKey: '0x4AAAAAAGljxqhrjwnCBRch',
                      onTokenReceived: (value) {
                        if (mounted) {
                          setState(() => token = value);
                        }
                      },
                      onTokenExpired: () {
                        if (mounted) {
                          setState(() => token = null);
                        }
                      },
                      onError: (_) {
                        if (mounted) {
                          setState(() => token = null);
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: busy ? null : authenticate,
                      child: Text(
                        busy
                            ? '安全驗證中…'
                            : registering
                            ? '建立測試帳號'
                            : '安全登入',
                      ),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () {
                              password.clear();
                              confirm.clear();

                              setState(() {
                                registering = !registering;
                              });
                            },
                      child: Text(registering ? '已有帳號？返回登入' : '尚未有帳號？立即註冊'),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Text(
                    '目前使用電子郵件驗證。'
                    '手機門號及 BLUE-SHIELD ID 登入'
                    '將於後續正式啟用。',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.blueGrey, fontSize: 12),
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

class AccountGate extends StatelessWidget {
  const AccountGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;

    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(body: Center(child: Text('帳號狀態異常，請重新開啟 App')));
        }

        final session = auth.currentSession;

        if (session == null) {
          return const AccountPage();
        }

        return ProfilePage(
          key: ValueKey(session.user.id),
          uid: session.user.id,
        );
      },
    );
  }
}

class ProfilePage extends StatefulWidget {
  final String uid;

  const ProfilePage({super.key, required this.uid});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final client = Supabase.instance.client;
  final controller = TextEditingController();

  String? shieldId;
  String? error;
  bool loading = true;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> loadProfile() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final data = await client
          .from('profiles')
          .select('blue_shield_id')
          .eq('id', widget.uid)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        shieldId = data?['blue_shield_id'] as String?;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          error = '無法安全讀取帳號資料';
        });
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> createProfile() async {
    if (busy || loading || error != null) return;

    final id = controller.text.trim().toLowerCase();

    if (!RegExp(r'^[a-z0-9_]{4,24}$').hasMatch(id)) {
      notify('ID 須為 4～24 個英文字母、數字或底線');
      return;
    }

    if (client.auth.currentUser?.id != widget.uid) {
      notify('登入狀態已變更，請重新登入');
      return;
    }

    setState(() => busy = true);

    try {
      await client.from('profiles').insert({
        'id': widget.uid,
        'blue_shield_id': id,
      });

      await loadProfile();
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        await loadProfile();

        if (mounted && shieldId == null) {
          notify('此 ID 無法使用，請更換');
        }
      } else {
        notify('帳號資料建立失敗');
      }
    } catch (_) {
      notify('連線失敗，請稍後再試');
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  void notify(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> logout() async {
    if (busy) return;

    setState(() => busy = true);

    try {
      await client.auth.signOut();
    } catch (_) {
      notify('登出未完成，請重試');
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BLUE-SHIELD'),
        actions: [
          IconButton(
            tooltip: '安全登出',
            onPressed: busy ? null : logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.verified_user, size: 72, color: Colors.teal),
                const SizedBox(height: 20),
                if (loading)
                  const Center(child: CircularProgressIndicator())
                else if (error != null) ...[
                  Text(error!),
                  FilledButton(
                    onPressed: loadProfile,
                    child: const Text('重新讀取'),
                  ),
                ] else if (shieldId == null) ...[
                  const Text('設定你的 BLUE-SHIELD ID'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    enabled: !busy,
                    maxLength: 24,
                    decoration: const InputDecoration(
                      labelText: '專屬 ID',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  FilledButton(
                    onPressed: busy ? null : createProfile,
                    child: const Text('確認建立 ID'),
                  ),
                ] else ...[
                  const Text(
                    '帳號驗證完成',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 24),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '@$shieldId',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(height: 16),
                  const Text('歡迎使用 BLUE-SHIELD', textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CommunicationPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.chat),
                    label: const Text('進入安全通訊中心'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AntiScamPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.security),
                    label: const Text('進入智慧防詐中心'),
                  ),

                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
