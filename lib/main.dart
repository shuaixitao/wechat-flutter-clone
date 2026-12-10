// 仿微信界面 Demo —— Flutter 跨平台，前端 + 本地假数据，无服务端。
// 不接真实微信、不登录任何账号。消息与朋友圈动态保存在本地
// (shared_preferences)，重启后仍在。
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color kWeChatGreen = Color(0xFF07C160);
const Color kBgGrey = Color(0xFFEDEDED);
const Color kDivider = Color(0xFFE5E5E5);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(WeChatCloneApp(prefs: prefs));
}

// ---------------- 数据模型（用 Map 存 JSON，简单可靠） ----------------

class Contact {
  final String id;
  final String name;
  final String initial; // 通讯录分组字母
  final String signature;
  final Color color;
  const Contact(this.id, this.name, this.initial, this.signature, this.color);
}

const List<Contact> kContacts = [
  Contact('c1', '陈晓明', 'C', '明天一起打球？', Color(0xFF4CAF50)),
  Contact('c2', '李雨晴', 'L', '正在追剧，勿扰', Color(0xFFE91E63)),
  Contact('c3', '王建国', 'W', '退休生活真好', Color(0xFF2196F3)),
  Contact('c4', '张丽华', 'Z', '花店老板娘', Color(0xFFFF9800)),
  Contact('c5', '刘子豪', 'L', '程序员，修 Bug 中', Color(0xFF9C27B0)),
  Contact('c6', '赵一鸣', 'Z', '出差深圳', Color(0xFF009688)),
  Contact('c7', '孙悦', 'S', '瑜伽教练', Color(0xFFFF5722)),
  Contact('c8', '周文博', 'Z', '摄影爱好者', Color(0xFF795548)),
  Contact('c9', '吴佳怡', 'W', '烘焙新手', Color(0xFF607D8B)),
  Contact('c10', '郑天宇', 'Z', '考研上岸！', Color(0xFF3F51B5)),
  Contact('c11', '妈妈', 'M', '', Color(0xFFE91E63)),
  Contact('c12', '老王', 'L', '', Color(0xFF4CAF50)),
];

Contact contactById(String id) =>
    kContacts.firstWhere((c) => c.id == id, orElse: () => kContacts[0]);

class ChatMsg {
  final String senderId; // 'me' 或联系人 id
  final String text;
  final DateTime time;
  ChatMsg(this.senderId, this.text, this.time);
  Map<String, dynamic> toJson() => {
        's': senderId,
        't': text,
        'time': time.toIso8601String(),
      };
  factory ChatMsg.fromJson(Map<String, dynamic> j) => ChatMsg(
        j['s'] as String,
        j['t'] as String,
        DateTime.parse(j['time'] as String),
      );
}

class Moment {
  final String id;
  final String authorId;
  final String text;
  final DateTime time;
  final List<String> likedBy; // 名字列表
  final List<String> comments; // "名字：内容"
  Moment(this.id, this.authorId, this.text, this.time,
      {List<String>? likedBy, List<String>? comments})
      : likedBy = likedBy ?? [],
        comments = comments ?? [];
  Map<String, dynamic> toJson() => {
        'id': id,
        'a': authorId,
        't': text,
        'time': time.toIso8601String(),
        'likes': likedBy,
        'comments': comments,
      };
  factory Moment.fromJson(Map<String, dynamic> j) => Moment(
        j['id'] as String,
        j['a'] as String,
        j['t'] as String,
        DateTime.parse(j['time'] as String),
        likedBy: List<String>.from(j['likes'] as List),
        comments: List<String>.from(j['comments'] as List),
      );
}

// 初始会话：联系人 id -> 消息列表
Map<String, List<ChatMsg>> seedConversations() {
  final now = DateTime.now();
  ChatMsg m(String s, String t, int minutesAgo) =>
      ChatMsg(s, t, now.subtract(Duration(minutes: minutesAgo)));
  return {
    'c1': [
      m('c1', '在吗？周末去打球啊', 180),
      m('me', '在的，周六下午几点？', 175),
      m('c1', '三点，老地方，不见不散', 170),
      m('c1', '记得带水，上次你又忘了', 168),
    ],
    'c2': [
      m('c2', '你看了昨晚那集吗？太好哭了', 45),
      m('me', '看了！结局没想到是这样', 40),
      m('c2', '下一季还得等一年，唉', 38),
    ],
    'c11': [
      m('c11', '天冷了，记得加衣服', 600),
      m('me', '知道了妈，你也注意身体', 590),
      m('c11', '周末回来吃饭吗？包饺子', 300),
    ],
    'c5': [
      m('me', '那个 Bug 修好了吗？', 130),
      m('c5', '修好了，是个空指针', 125),
      m('c5', '已经发版了，你测一下', 120),
    ],
    'c4': [
      m('c4', '新到的向日葵很新鲜，要不要给你留一束？', 900),
      m('me', '留一束，周六去取', 880),
    ],
    'c12': [
      m('c12', '老地方喝茶，来不来？', 1500),
      m('me', '今天不行，改天', 1490),
    ],
  };
}

List<Moment> seedMoments() {
  final now = DateTime.now();
  return [
    Moment('m1', 'c2', '周末去爬山，山顶的云海太美了，值了！',
        now.subtract(const Duration(hours: 2)),
        likedBy: ['陈晓明', '孙悦'], comments: ['孙悦：下次带我一个！']),
    Moment('m2', 'c8', '新入手的镜头，第一张试拍，感觉还不错。',
        now.subtract(const Duration(hours: 5)),
        likedBy: ['我', '吴佳怡'], comments: []),
    Moment('m3', 'c9', '今天烤了巴斯克蛋糕，第一次做居然成功了，开心！',
        now.subtract(const Duration(hours: 9)),
        likedBy: ['张丽华'], comments: ['张丽华：给我留一块～', '我：看起来就好吃']),
    Moment('m4', 'c10', '考研上岸！感谢这一年努力的自己。',
        now.subtract(const Duration(days: 1)),
        likedBy: ['我', '陈晓明', '李雨晴', '刘子豪'],
        comments: ['刘子豪：恭喜恭喜！']),
  ];
}

const Map<String, List<String>> kAutoReplies = {
  'c1': ['哈哈，好啊', '行，就这么定了', '收到！'],
  'c2': ['真的吗？', '我也觉得！', '哈哈哈'],
  'c11': ['好的，知道了', '嗯嗯', '你也是，注意身体'],
  'c5': ['OK', '我看一下', '收到，辛苦了'],
  'c4': ['好的', '谢谢！', '周六见'],
  'c12': ['好', '改天约', '行'],
};

String fmtTime(DateTime t) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final diff = today.difference(day).inDays;
  final hhmm =
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  if (diff == 0) return hhmm;
  if (diff == 1) return '昨天 $hhmm';
  if (diff < 7) {
    const week = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return week[t.weekday - 1];
  }
  return '${t.month}月${t.day}日';
}

Widget avatar(Contact c, {double size = 44}) {
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: c.color,
      borderRadius: BorderRadius.circular(6),
    ),
    alignment: Alignment.center,
    child: Text(
      c.name[0],
      style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.42,
          fontWeight: FontWeight.bold),
    ),
  );
}

// ---------------- App ----------------

class WeChatCloneApp extends StatelessWidget {
  final SharedPreferences prefs;
  const WeChatCloneApp({super.key, required this.prefs});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '仿微信 Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kWeChatGreen),
        scaffoldBackgroundColor: kBgGrey,
        appBarTheme: const AppBarThemeData(
          backgroundColor: kBgGrey,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
              color: Colors.black, fontSize: 17, fontWeight: FontWeight.w600),
          iconTheme: IconThemeData(color: Colors.black),
        ),
      ),
      home: HomePage(prefs: prefs),
    );
  }
}

class HomePage extends StatefulWidget {
  final SharedPreferences prefs;
  const HomePage({super.key, required this.prefs});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  late Map<String, List<ChatMsg>> _convs;
  late List<Moment> _moments;
  final Map<String, int> _unread = {'c1': 2, 'c2': 1, 'c11': 1};
  String _chatQuery = '';
  String _contactQuery = '';
  String? _selectedChatId; // 宽屏双栏用

  @override
  void initState() {
    super.initState();
    _convs = _loadConvs();
    _moments = _loadMoments();
  }

  Map<String, List<ChatMsg>> _loadConvs() {
    final raw = widget.prefs.getString('wx_convs_v1');
    if (raw == null) return seedConversations();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(
          k,
          (v as List)
              .map((e) => ChatMsg.fromJson(e as Map<String, dynamic>))
              .toList()));
    } catch (_) {
      return seedConversations();
    }
  }

  List<Moment> _loadMoments() {
    final raw = widget.prefs.getString('wx_moments_v1');
    if (raw == null) return seedMoments();
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Moment.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return seedMoments();
    }
  }

  Future<void> _saveConvs() async {
    final map = _convs.map((k, v) => MapEntry(k, v.map((m) => m.toJson()).toList()));
    await widget.prefs.setString('wx_convs_v1', jsonEncode(map));
  }

  Future<void> _saveMoments() async {
    await widget.prefs.setString(
        'wx_moments_v1', jsonEncode(_moments.map((m) => m.toJson()).toList()));
  }

  void _sendMessage(String contactId, String text) {
    if (text.trim().isEmpty) return;
    setState(() {
      _convs.putIfAbsent(contactId, () => []);
      _convs[contactId]!.add(ChatMsg('me', text.trim(), DateTime.now()));
    });
    _saveConvs();
    // 假人自动回复
    final replies = kAutoReplies[contactId] ?? ['收到', '好的', '哈哈'];
    final reply = replies[Random().nextInt(replies.length)];
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() {
        _convs[contactId]!.add(ChatMsg(contactId, reply, DateTime.now()));
      });
      _saveConvs();
    });
  }

  void _openChat(String contactId) {
    setState(() {
      _unread.remove(contactId);
      _selectedChatId = contactId;
    });
    final wide = MediaQuery.of(context).size.width > 700;
    if (!wide) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ChatPage(
          contact: contactById(contactId),
          messages: _convs[contactId] ?? [],
          onSend: (t) => _sendMessage(contactId, t),
        ),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width > 700;
    final titles = ['微信', '通讯录', '发现', '我'];
    final totalUnread = _unread.values.fold(0, (a, b) => a + b);
    return Scaffold(
      appBar: _tab == 3
          ? null
          : AppBar(
              title: Text(titles[_tab]),
              actions: [
                IconButton(
                  icon: const Icon(Icons.search),
                  tooltip: '搜索',
                  onPressed: () => _showSearch(context),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  tooltip: '发起群聊 / 添加朋友（演示）',
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('演示版：发起群聊、添加朋友暂未实现')),
                    );
                  },
                ),
              ],
            ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Row(
            children: [
              Expanded(child: _buildTabBody()),
              if (wide && _tab == 0 && _selectedChatId != null)
                Container(
                  width: 560,
                  decoration: const BoxDecoration(
                    border: Border(left: BorderSide(color: kDivider)),
                  ),
                  child: ChatPage(
                    contact: contactById(_selectedChatId!),
                    messages: _convs[_selectedChatId!] ?? [],
                    onSend: (t) => _sendMessage(_selectedChatId!, t),
                    embedded: true,
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFFF7F7F7),
        selectedItemColor: kWeChatGreen,
        unselectedItemColor: Colors.black54,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        onTap: (i) => setState(() => _tab = i),
        items: [
          BottomNavigationBarItem(
            icon: _badge(Icons.chat_bubble, totalUnread),
            label: '微信',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.contacts_outlined),
            activeIcon: Icon(Icons.contacts),
            label: '通讯录',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: '发现',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: '我',
          ),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, int count) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon),
        if (count > 0)
          Positioned(
            right: -6,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('$count',
                  style: const TextStyle(color: Colors.white, fontSize: 10)),
            ),
          ),
      ],
    );
  }

  Widget _buildTabBody() {
    switch (_tab) {
      case 0:
        return _chatList();
      case 1:
        return _contactsList();
      case 2:
        return _momentsFeed();
      default:
        return _mePage();
    }
  }

  // ---------------- 微信：聊天列表 ----------------
  Widget _chatList() {
    final ids = _convs.keys.toList()
      ..sort((a, b) {
        final ta = _convs[a]!.last.time;
        final tb = _convs[b]!.last.time;
        return tb.compareTo(ta);
      });
    final filtered = ids.where((id) {
      if (_chatQuery.isEmpty) return true;
      final c = contactById(id);
      final last = _convs[id]!.last.text;
      return c.name.contains(_chatQuery) || last.contains(_chatQuery);
    }).toList();
    return Column(
      children: [
        if (_chatQuery.isNotEmpty)
          _queryChip('正在搜索“$_chatQuery”', () {
            setState(() => _chatQuery = '');
          }),
        Expanded(
          child: ListView.separated(
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const Divider(
                height: 1, indent: 72, color: kDivider),
            itemBuilder: (context, i) {
              final id = filtered[i];
              final c = contactById(id);
              final msgs = _convs[id]!;
              final last = msgs.last;
              final unread = _unread[id] ?? 0;
              return ListTile(
                tileColor:
                    _selectedChatId == id ? Colors.white : Colors.transparent,
                leading: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    avatar(c),
                    if (unread > 0)
                      Positioned(
                        right: -4,
                        top: -4,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                              color: Colors.red, shape: BoxShape.circle),
                          child: Text('$unread',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 10)),
                        ),
                      ),
                  ],
                ),
                title: Text(c.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(last.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.black54)),
                trailing: Text(fmtTime(last.time),
                    style:
                        const TextStyle(color: Colors.black45, fontSize: 12)),
                onTap: () => _openChat(id),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _queryChip(String text, VoidCallback onClear) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(text)),
          TextButton(onPressed: onClear, child: const Text('清除')),
        ],
      ),
    );
  }

  void _showSearch(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        final ctrl = TextEditingController();
        return AlertDialog(
          title: const Text('搜索'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            decoration: const InputDecoration(
                hintText: '搜聊天记录 / 联系人', border: OutlineInputBorder()),
            onSubmitted: (v) {
              setState(() {
                _chatQuery = v.trim();
                _contactQuery = v.trim();
                _tab = 0;
              });
              Navigator.of(ctx).pop();
            },
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('取消')),
            TextButton(
              onPressed: () {
                setState(() {
                  _chatQuery = ctrl.text.trim();
                  _contactQuery = ctrl.text.trim();
                  _tab = 0;
                });
                Navigator.of(ctx).pop();
              },
              child: const Text('搜索'),
            ),
          ],
        );
      },
    );
  }

  // ---------------- 通讯录 ----------------
  Widget _contactsList() {
    final filtered = kContacts.where((c) {
      if (_contactQuery.isEmpty) return true;
      return c.name.contains(_contactQuery);
    }).toList()
      ..sort((a, b) => a.initial.compareTo(b.initial));
    final groups = <String, List<Contact>>{};
    for (final c in filtered) {
      groups.putIfAbsent(c.initial, () => []).add(c);
    }
    final letters = groups.keys.toList()..sort();
    return Column(
      children: [
        if (_contactQuery.isNotEmpty)
          _queryChip('正在搜索“$_contactQuery”', () {
            setState(() => _contactQuery = '');
          }),
        Expanded(
          child: ListView(
            children: [
              _contactRow('新的朋友', Icons.person_add_alt, Colors.orange,
                  '演示：暂无新朋友请求'),
              _contactRow('群聊', Icons.group, Colors.green, '演示：暂无群聊'),
              _contactRow('标签', Icons.label_outline, Colors.blue, '演示：暂无标签'),
              _contactRow('公众号', Icons.article_outlined, Colors.teal,
                  '演示：暂无公众号'),
              for (final letter in letters) ...[
                Container(
                  color: kBgGrey,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  alignment: Alignment.centerLeft,
                  child: Text(letter,
                      style: const TextStyle(color: Colors.black54)),
                ),
                for (final c in groups[letter]!)
                  ListTile(
                    leading: avatar(c),
                    title: Text(c.name),
                    subtitle: c.signature.isEmpty
                        ? null
                        : Text(c.signature,
                            style: const TextStyle(color: Colors.black45)),
                    onTap: () => _openChat(c.id),
                  ),
              ],
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                    child: Text('12 位联系人',
                        style: TextStyle(color: Colors.black45))),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _contactRow(
      String title, IconData icon, Color color, String toast) {
    return ListTile(
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(6)),
        child: Icon(icon, color: Colors.white),
      ),
      title: Text(title),
      onTap: () {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(toast)));
      },
    );
  }

  // ---------------- 发现：朋友圈 ----------------
  Widget _momentsFeed() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          child: ListTile(
            leading: avatar(const Contact('me', '我', 'W', '', Color(0xFF07C160))),
            title: const Text('我的朋友圈'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('演示版：只展示下方动态流')),
              );
            },
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: _moments.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Text('朋友圈',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: kWeChatGreen),
                        onPressed: _postMoment,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('发一条'),
                      ),
                    ],
                  ),
                );
              }
              final m = _moments[i - 1];
              final author = contactById(m.authorId);
              final liked = m.likedBy.contains('我');
              return Container(
                color: Colors.white,
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    avatar(author, size: 40),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(author.name,
                              style: const TextStyle(
                                  color: Color(0xFF576B95),
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(m.text),
                          const SizedBox(height: 6),
                          Text(fmtTime(m.time),
                              style: const TextStyle(
                                  color: Colors.black45, fontSize: 12)),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              TextButton.icon(
                                onPressed: () {
                                  setState(() {
                                    if (liked) {
                                      m.likedBy.remove('我');
                                    } else {
                                      m.likedBy.add('我');
                                    }
                                  });
                                  _saveMoments();
                                },
                                icon: Icon(
                                    liked
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    size: 18,
                                    color:
                                        liked ? Colors.red : Colors.black54),
                                label: Text(liked ? '已赞' : '点赞',
                                    style: const TextStyle(
                                        color: Colors.black54)),
                              ),
                              TextButton.icon(
                                onPressed: () => _commentMoment(m),
                                icon: const Icon(Icons.comment_outlined,
                                    size: 18, color: Colors.black54),
                                label: const Text('评论',
                                    style: TextStyle(color: Colors.black54)),
                              ),
                            ],
                          ),
                          if (m.likedBy.isNotEmpty)
                            Text('👍 ${m.likedBy.join('、')}',
                                style: const TextStyle(
                                    color: Color(0xFF576B95), fontSize: 13)),
                          if (m.comments.isNotEmpty)
                            ...m.comments.map((c) => Padding(
                                  padding:
                                      const EdgeInsets.only(top: 2),
                                  child: Text(c,
                                      style: const TextStyle(fontSize: 13)),
                                )),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _postMoment() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('发一条朋友圈'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
              hintText: '这一刻的想法…', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kWeChatGreen),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              setState(() {
                _moments.insert(
                    0,
                    Moment('m${DateTime.now().millisecondsSinceEpoch}',
                        'me', ctrl.text.trim(), DateTime.now()));
              });
              _saveMoments();
              Navigator.of(ctx).pop();
            },
            child: const Text('发表'),
          ),
        ],
      ),
    );
  }

  void _commentMoment(Moment m) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('评论'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
              hintText: '写下你的评论…', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kWeChatGreen),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              setState(() {
                m.comments.add('我：${ctrl.text.trim()}');
              });
              _saveMoments();
              Navigator.of(ctx).pop();
            },
            child: const Text('发送'),
          ),
        ],
      ),
    );
  }

  // ---------------- 我 ----------------
  Widget _mePage() {
    return ListView(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              avatar(const Contact('me', '我', 'W', '', Color(0xFF07C160)),
                  size: 64),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('我',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('微信号：demo_user_001',
                        style: TextStyle(color: Colors.black54)),
                    Text('演示账号，非真实微信',
                        style: TextStyle(color: Colors.black45, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.qr_code, size: 28),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _meRow(Icons.payment_outlined, '服务', '钱包、支付等（演示）'),
        _meRow(Icons.star_border, '收藏', '演示：暂无收藏'),
        _meRow(Icons.photo_library_outlined, '朋友圈', '查看我的动态（演示）'),
        _meRow(Icons.credit_card_outlined, '卡包', '演示：暂无卡券'),
        _meRow(Icons.emoji_emotions_outlined, '表情', '演示：表情商店未接入'),
        const SizedBox(height: 8),
        _meRow(Icons.settings_outlined, '设置', '通用、账号与安全等（演示）'),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Center(
            child: Text('仿微信界面 Demo · 仅本地假数据，不接真实微信',
                style: TextStyle(color: Colors.black45, fontSize: 12)),
          ),
        ),
      ],
    );
  }

  Widget _meRow(IconData icon, String title, String toast) {
    return Container(
      color: Colors.white,
      child: ListTile(
        leading: Icon(icon, color: kWeChatGreen),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right, color: Colors.black38),
        onTap: () {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(toast)));
        },
      ),
    );
  }
}

// ---------------- 聊天详情页 ----------------

class ChatPage extends StatefulWidget {
  final Contact contact;
  final List<ChatMsg> messages;
  final void Function(String) onSend;
  final bool embedded;
  const ChatPage({
    super.key,
    required this.contact,
    required this.messages,
    required this.onSend,
    this.embedded = false,
  });
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _jumpToBottom();
    final body = Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.all(12),
            itemCount: widget.messages.length,
            itemBuilder: (context, i) {
              final m = widget.messages[i];
              final mine = m.senderId == 'me';
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment:
                      mine ? MainAxisAlignment.end : MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!mine) ...[
                      avatar(widget.contact, size: 36),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: mine ? const Color(0xFF95EC69) : Colors.white,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.text, style: const TextStyle(fontSize: 15)),
                            const SizedBox(height: 2),
                            Text(fmtTime(m.time),
                                style: const TextStyle(
                                    fontSize: 10, color: Colors.black45)),
                          ],
                        ),
                      ),
                    ),
                    if (mine) const SizedBox(width: 8),
                  ],
                ),
              );
            },
          ),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.mic_none),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('演示版：语音消息暂不支持')),
                  );
                },
              ),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  decoration: const InputDecoration(
                    hintText: '发消息…',
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onSubmitted: (_) => _doSend(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: kWeChatGreen),
                onPressed: _doSend,
                child: const Text('发送'),
              ),
            ],
          ),
        ),
      ],
    );

    if (widget.embedded) {
      return Scaffold(
        backgroundColor: kBgGrey,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(widget.contact.name),
        ),
        body: body,
      );
    }
    return Scaffold(
      backgroundColor: kBgGrey,
      appBar: AppBar(title: Text(widget.contact.name)),
      body: body,
    );
  }

  void _doSend() {
    final text = _ctrl.text;
    if (text.trim().isEmpty) return;
    widget.onSend(text);
    _ctrl.clear();
  }
}
