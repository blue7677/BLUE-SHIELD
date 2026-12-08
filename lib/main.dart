
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'register_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://qktpyancotfcxajcjzoc.supabase.co',
    publishableKey: 'sb_publishable_lnEes3a005uZLR4Ma_frsw_dqMRJbCH',
  );

  runApp(const BlueShieldApp());
}

class BlueShieldApp extends StatelessWidget {
  const BlueShieldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BLUE-SHIELD',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087EAA),
        ),
        scaffoldBackgroundColor: const Color(0xFFF3F7FA),
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool phoneLogin = true;
  final phoneController = TextEditingController();
  final idController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() {
    phoneController.dispose();
    idController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void login() {
    if (phoneLogin) {
      if (phoneController.text.trim().isEmpty) {
        showMessage('請輸入手機門號');
        return;
      }
      showMessage('登入流程原型：下一階段將接入簡訊驗證');
    } else {
      if (idController.text.trim().isEmpty ||
          passwordController.text.isEmpty) {
        showMessage('請輸入 BLUE-SHIELD ID 及密碼');
        return;
      }
      showMessage('登入流程原型：下一階段將接入安全驗證');
    }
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
                  const SizedBox(height: 30),
                  const Icon(
                    Icons.shield_moon,
                    size: 76,
                    color: Color(0xFF087EAA),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'BLUE-SHIELD',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: Color(0xFF12334B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '智慧安全通訊平台',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.blueGrey),
                  ),
                  const SizedBox(height: 42),
                  const Text(
                    '歡迎使用',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '請選擇登入方式',
                    style: TextStyle(color: Colors.blueGrey),
                  ),
                  const SizedBox(height: 22),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: true,
                        label: Text('手機門號'),
                        icon: Icon(Icons.phone_iphone),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text('BLUE-SHIELD ID'),
                        icon: Icon(Icons.alternate_email),
                      ),
                    ],
                    selected: {phoneLogin},
                    onSelectionChanged: (selection) {
                      setState(() {
                        phoneLogin = selection.first;
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  if (phoneLogin) ...[
                    const Text(
                      '手機門號',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        hintText: '請輸入手機號碼',
                        prefixIcon: const Icon(Icons.phone),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      '登入時將透過簡訊驗證身分',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ] else ...[
                    const Text(
                      'BLUE-SHIELD ID',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: idController,
                      decoration: InputDecoration(
                        hintText: '例如：blue2026',
                        prefixIcon: const Icon(Icons.alternate_email),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      '密碼',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        hintText: '請輸入密碼',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                  FilledButton(
                    onPressed: login,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      backgroundColor: const Color(0xFF087EAA),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      '登入 BLUE-SHIELD',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RegisterPage(),
                        ),
                      );
                    },
                    child: const Text('尚未有帳號？立即註冊'),
                  ),
                  const SizedBox(height: 24),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_user,
                          size: 16, color: Colors.teal),
                      SizedBox(width: 6),
                      Text(
                        '安全通訊・智慧防詐・保護隱私',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ],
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
