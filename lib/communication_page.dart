import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommunicationPage extends StatefulWidget {
  const CommunicationPage({super.key});

  @override
  State<CommunicationPage> createState() => _CommunicationPageState();
}

class _CommunicationPageState extends State<CommunicationPage> {
  final client = Supabase.instance.client;
  final search = TextEditingController();

  List<Map<String, dynamic>> results = [];
  List<Map<String, dynamic>> requests = [];
  List<Map<String, dynamic>> friends = [];

  final Set<String> invited = {};
  bool busy = false;
  bool loadFailed = false;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void notify(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> runTask(Future<void> Function() task) async {
    if (busy || !mounted) return;
    setState(() => busy = true);
    try {
      if (client.auth.currentUser == null) {
        throw StateError('未登入');
      }
      await task();
    } catch (_) {
      notify('操作失敗，請稍後重試');
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> loadData() async {
    final uid = client.auth.currentUser!.id;

    final incoming = await client
        .from('friend_requests')
        .select('id,sender_id,created_at')
        .eq('receiver_id', uid)
        .eq('status', 'pending')
        .order('created_at');

    final contacts = await client.rpc('get_my_friends');

    if (!mounted) return;

    setState(() {
      requests = List<Map<String, dynamic>>.from(incoming);
      friends = List<Map<String, dynamic>>.from(contacts);
      loadFailed = false;
    });
  }

  Future<void> refresh() => runTask(() async {
    try {
      await loadData();
    } catch (_) {
      if (mounted) {
        setState(() => loadFailed = true);
      }
      rethrow;
    }
  });

  Future<void> findUser() => runTask(() async {
    final id = search.text.trim().toLowerCase();

    if (!RegExp(r'^[a-z0-9_]{4,24}$').hasMatch(id)) {
      notify('請輸入有效的 BLUE-SHIELD ID');
      return;
    }

    setState(() => results = []);

    final data = await client.rpc(
      'search_blue_shield_user',
      params: {'p_shield_id': id},
    );

    if (!mounted) return;

    setState(() {
      results = List<Map<String, dynamic>>.from(data);
    });

    if (results.isEmpty) {
      notify('找不到可加入的帳號');
    }
  });

  Future<void> invite(String userId) => runTask(() async {
    await client.rpc('send_friend_request', params: {'p_receiver_id': userId});

    if (!mounted) return;

    setState(() => invited.add(userId));
    notify('好友邀請已送出');
  });

  Future<void> respond(String requestId, bool accept) => runTask(() async {
    final ok = await client.rpc(
      'respond_friend_request',
      params: {'p_request_id': requestId, 'p_accept': accept},
    );

    if (ok != true) {
      notify('邀請處理未完成');
      return;
    }

    notify(accept ? '已接受好友邀請' : '已拒絕好友邀請');
    await loadData();
  });

  Future<void> block(String userId, String name) async {
    if (busy) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('封鎖使用者'),
        content: Text('確定封鎖 $name？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('確認封鎖'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    await runTask(() async {
      final ok = await client.rpc(
        'block_user',
        params: {'p_blocked_id': userId},
      );

      if (ok != true) {
        notify('封鎖未完成');
        return;
      }

      if (!mounted) return;

      setState(() {
        results.removeWhere((u) => u['user_id'] == userId);
      });

      notify('已封鎖使用者');
      await loadData();
    });
  }

  Future<void> openChat(Map<String, dynamic> friend) async {
    final conversationId = friend['conversation_id'];

    if (conversationId == null) {
      notify('尚未建立聊天室');
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ShieldChatPage(
          conversationId: conversationId as String,
          name: friend['shield_id'].toString(),
        ),
      ),
    );

    if (mounted) await refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BLUE-SHIELD 通訊中心'),
        actions: [
          IconButton(
            tooltip: '重新整理',
            onPressed: busy ? null : refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(Icons.verified_user, size: 60, color: Colors.teal),
              const SizedBox(height: 20),
              TextField(
                controller: search,
                maxLength: 24,
                enabled: !busy,
                decoration: const InputDecoration(
                  labelText: '搜尋 BLUE-SHIELD ID',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
              FilledButton(
                onPressed: busy ? null : findUser,
                child: const Text('搜尋好友'),
              ),
              if (busy) const LinearProgressIndicator(),
              ...results.map(
                (user) => ListTile(
                  leading: const Icon(Icons.person),
                  title: Text('@${user['shield_id']}'),
                  trailing: TextButton(
                    onPressed: busy || invited.contains(user['user_id'])
                        ? null
                        : () => invite(user['user_id'] as String),
                    child: Text(
                      invited.contains(user['user_id']) ? '已送出' : '加入好友',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Divider(),
              Text(
                '好友邀請 (${requests.length})',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (loadFailed) const Text('資料讀取失敗，請重新整理'),
              if (requests.isEmpty && !loadFailed)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('目前沒有待處理邀請'),
                ),
              ...requests.map(
                (request) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('收到好友邀請'),
                        Text(
                          '帳號識別碼：${request['sender_id']}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            FilledButton(
                              onPressed: busy
                                  ? null
                                  : () =>
                                        respond(request['id'] as String, true),
                              child: const Text('接受'),
                            ),
                            OutlinedButton(
                              onPressed: busy
                                  ? null
                                  : () =>
                                        respond(request['id'] as String, false),
                              child: const Text('拒絕'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Divider(),
              Text(
                '我的好友 (${friends.length})',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (friends.isEmpty && !loadFailed)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('目前沒有好友'),
                ),
              ...friends.map(
                (friend) => Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text('@${friend['shield_id']}'),
                    onTap: busy ? null : () => openChat(friend),
                    trailing: PopupMenuButton<String>(
                      enabled: !busy,
                      onSelected: (value) {
                        if (value == 'chat') {
                          openChat(friend);
                        } else if (value == 'block') {
                          block(
                            friend['user_id'] as String,
                            friend['shield_id'].toString(),
                          );
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'chat', child: Text('開始聊天')),
                        PopupMenuItem(value: 'block', child: Text('封鎖使用者')),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShieldChatPage extends StatefulWidget {
  final String conversationId;
  final String name;

  const ShieldChatPage({
    super.key,
    required this.conversationId,
    required this.name,
  });

  @override
  State<ShieldChatPage> createState() => _ShieldChatPageState();
}

class _ShieldChatPageState extends State<ShieldChatPage> {
  final client = Supabase.instance.client;
  final input = TextEditingController();

  List<Map<String, dynamic>> messages = [];
  Timer? timer;

  bool loading = false;
  bool sending = false;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    loadMessages();
    timer = Timer.periodic(const Duration(seconds: 5), (_) => loadMessages());
  }

  @override
  void dispose() {
    timer?.cancel();
    input.dispose();
    super.dispose();
  }

  void notify(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> loadMessages() async {
    if (loading || !mounted) return;
    loading = true;

    try {
      if (client.auth.currentUser == null) {
        throw StateError('未登入');
      }

      final data = await client
          .from('messages')
          .select('id,sender_id,content,created_at')
          .eq('conversation_id', widget.conversationId)
          .order('created_at', ascending: false)
          .limit(100);

      if (!mounted) return;

      setState(() {
        messages = List<Map<String, dynamic>>.from(data);
        failed = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          messages = [];
          failed = true;
        });
      }
    } finally {
      loading = false;
    }
  }

  Future<void> send() async {
    if (sending || failed) return;

    final content = input.text.trim();
    if (content.isEmpty || content.length > 4000) {
      return;
    }

    setState(() => sending = true);

    try {
      if (client.auth.currentUser == null) {
        throw StateError('未登入');
      }

      await client.rpc(
        'send_message',
        params: {
          'p_conversation_id': widget.conversationId,
          'p_content': content,
        },
      );

      if (!mounted) return;

      input.clear();
      await loadMessages();
    } catch (_) {
      notify('訊息發送失敗，請稍後重試');
    } finally {
      if (mounted) {
        setState(() => sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = client.auth.currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: Text('@${widget.name}'),
        actions: [
          IconButton(onPressed: loadMessages, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(10),
                child: Text('開發測試版・尚未啟用端對端加密', style: TextStyle(fontSize: 12)),
              ),
              if (failed) const Text('訊息讀取失敗，請重新整理'),
              Expanded(
                child: ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (_, index) {
                    final message = messages[index];
                    final mine = message['sender_id'] == uid;

                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 460),
                        margin: const EdgeInsets.all(5),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: mine
                              ? Colors.teal.shade100
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          message['content'].toString(),
                          style: const TextStyle(color: Colors.black87),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: input,
                          enabled: !sending && !failed,
                          maxLength: 4000,
                          minLines: 1,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText: '輸入訊息',
                            counterText: '',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: '發送訊息',
                        onPressed: sending || failed ? null : send,
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
