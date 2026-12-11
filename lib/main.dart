// 仿微信界面 Demo —— Flutter 跨平台，前端 + 本地假数据，无服务端。
// 不接真实微信、不登录任何账号。消息与朋友圈动态保存在本地
// (shared_preferences)，重启后仍在。
//
// 设计参考：腾讯官方 WeUI（https://github.com/Tencent/weui，MIT），
// WeUI 是 HTML/CSS 库、不是 Flutter 包，所以这里是“按 WeUI 的设计
// 语言在 Flutter 里复刻”，不是 pub 依赖。Token 取自 WeUI 官方
// light 主题（src/style/base/theme/vars/light.less）：
//   BRAND #07C160 / LIGHTGREEN（发送气泡） #95EC69 / RED（未读） #FA5151
//   BG-0 #EDEDED（聊天底色）/ BG-1 #F7F7F7（Tab 栏、输入栏）/ BG-2 #FFFFFF（Cell）
//   FG-0 rgba(0,0,0,0.9) / FG-1 rgba(0,0,0,0.55) / FG-2 rgba(0,0,0,0.3)
//   FG-3 rgba(0,0,0,0.1)（分割线）/ LINK #576B95（名字/链接蓝）
//   Cell 高 56、字号 17、内边距 16（src/style/base/variable/weui-cell.less）
//
// 2026-12-11 按 dickwu/apple-design-skill（Apple HIG，123 页官方指引，
// 2026-12-04 核对）学了一版：骨架还是微信，质感按苹果来 ——
//   分组底 #F2F2F7（systemGroupedBackground）、列表收进圆角 14 的白卡、
//   次要文字 rgba(60,60,67,0.73)、圆角 10/14/22、毛玻璃只用在 Tab 栏和
//   输入栏这类功能层（materials.md › Liquid Glass：功能层浮在内容之上，
//   绝不用在内容层）、气泡改成 iMessage 式大圆角。品牌绿 #07C160 只做
//   唯一强调色（branding.md：品牌色留给主操作和状态），不再到处刷绿。
import 'dart:convert';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------- WeUI 设计 Token ----------------
const Color kBrand = Color(0xFF07C160); // WeUI BRAND
const Color kBrandDark = Color(0xFF06AE56); // BRAND-90，按压态
const Color kBrandLight = Color(0xFF38CD7F); // BRAND-120
const Color kBg0 = Color(0xFFF2F2F7); // Apple 分组底 systemGroupedBackground（原 WeUI #EDEDED）
const Color kBg1 = Color(0xFFF7F7F7); // WeUI BG-1：Tab 栏、输入栏、分组头
const Color kBg2 = Color(0xFFFFFFFF); // WeUI BG-2：Cell 白底
const Color kFg0 = Color(0xE6000000); // FG-0，标题/正文
const Color kFg1 = Color(0x8C000000); // FG-1，副文案
const Color kFg2 = Color(0x4D000000); // FG-2，时间/提示
const Color kLine = Color(0x1A000000); // FG-3，0.1 分割线
const Color kLineDark = Color(0x26000000); // FG-4，0.15
const Color kSentBubble = Color(0xFF95EC69); // LIGHTGREEN-100，发送气泡
const Color kRecvBubble = Color(0xFFFFFFFF); // 接收气泡白底
const Color kRecvBorder = Color(0xFFE5E5E5); // 接收气泡描边
const Color kBadgeRed = Color(0xFFFA5151); // RED-100，未读角标
const Color kLink = Color(0xFF576B95); // LINK，名字/链接蓝
const Color kTabUnselected = Color(0xFF8E8E93); // Tab 未选中灰
const Color kToastBg = Color(0xFF4C4C4C); // BG-4，Toast 底色

// ---------------- Apple HIG 质感 Token（apple-design-skill › tokens.md） ----------------
const Color kCardShadow = Color(0x14000000); // 卡片软阴影，8% 黑
const Color kFgSecondary = Color(0xBA3C3C43); // rgba(60,60,67,0.73)，次要文字，浅色底对比度 ≥4.5:1
const Color kSearchFill = Color(0x1F787880); // rgba(120,120,128,0.12)，iOS 搜索框底
const double kRadiusCard = 14; // 分组卡片圆角
const double kRadiusBubble = 18; // 气泡大圆角（iMessage 式）
const double kRadiusBubbleTail = 4; // 气泡靠头像一侧的小圆角

// 旧名字保留，别处引用不改
const Color kWeChatGreen = kBrand;
const Color kBgGrey = kBg0;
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

// 头像色：WeUI  muted 色板，拒绝之前那种高饱和粉/紫/蓝 Material 色。
const List<Contact> kContacts = [
  Contact('c1', '陈晓明', 'C', '明天一起打球？', Color(0xFF6FA287)),
  Contact('c2', '李雨晴', 'L', '正在追剧，勿扰', Color(0xFF8A9BC7)),
  Contact('c3', '王建国', 'W', '退休生活真好', Color(0xFFC49A6C)),
  Contact('c4', '张丽华', 'Z', '花店老板娘', Color(0xFFC98A8A)),
  Contact('c5', '刘子豪', 'L', '程序员，修 Bug 中', Color(0xFF7E8FC7)),
  Contact('c6', '赵一鸣', 'Z', '出差深圳', Color(0xFF5FA8A0)),
  Contact('c7', '孙悦', 'S', '瑜伽教练', Color(0xFFD09A5A)),
  Contact('c8', '周文博', 'Z', '摄影爱好者', Color(0xFF8A7FB8)),
  Contact('c9', '吴佳怡', 'W', '烘焙新手', Color(0xFF9A8A7A)),
  Contact('c10', '郑天宇', 'Z', '考研上岸！', Color(0xFF6B8FBF)),
  Contact('c11', '妈妈', 'M', '', Color(0xFFB07A8A)),
  Contact('c12', '老王', 'L', '', Color(0xFF7A9E7E)),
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
  if (diff == 1) return '昨天';
  if (diff < 7) {
    const week = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return week[t.weekday - 1];
  }
  return '${t.month}月${t.day}日';
}

/// 聊天内居中时间条：周六 15:03 / 今天 09:41 这类。
String fmtChatTime(DateTime t) {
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
    return '${week[t.weekday - 1]} $hhmm';
  }
  return '${t.month}月${t.day}日 $hhmm';
}

// ---------------- WeUI 基础小部件 ----------------

/// 微信头像：48px 圆角 12px（Apple 连续圆角质感，告别 4px 直角），白字首字。
Widget avatar(Contact c, {double size = 48}) {
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: c.color,
      borderRadius: BorderRadius.circular(12),
    ),
    alignment: Alignment.center,
    child: Text(
      c.name[0],
      style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w600),
    ),
  );
}

/// 未读角标：WeUI 红 #FA5151，白边，最小 18px，数字 11px。
Widget unreadBadge(int count, {double size = 18}) {
  final text = count > 99 ? '99+' : '$count';
  return Container(
    constraints: BoxConstraints(minWidth: size, minHeight: size),
    padding: const EdgeInsets.symmetric(horizontal: 4),
    decoration: BoxDecoration(
      color: kBadgeRed,
      borderRadius: BorderRadius.circular(size / 2),
      border: Border.all(color: Colors.white, width: 1.5),
    ),
    alignment: Alignment.center,
    child: Text(text,
        style: const TextStyle(
            color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
  );
}

/// iOS 式搜索条：分组底上的灰色 pill（rgba(120,120,128,0.12)，圆角 10），
/// 放大镜 + “搜索”灰字，不再是白色卡片。
Widget weChatSearchBar({VoidCallback? onTap, String hint = '搜索'}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: kSearchFill,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search, size: 18, color: kFgSecondary),
            const SizedBox(width: 4),
            Text(hint,
                style: const TextStyle(color: kFgSecondary, fontSize: 15)),
          ],
        ),
      ),
    ),
  );
}

/// WeUI 风格弹窗：白底圆角 12，标题 17 加粗居中，按钮上下/左右用分割线隔开，
/// 取消灰字、确认品牌绿。替代默认 Material AlertDialog（蓝紫按钮）。
Future<String?> weuiPromptDialog(BuildContext context,
    {required String title,
    required String hint,
    int maxLines = 1,
    String confirmText = '确定'}) async {
  final ctrl = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    barrierColor: const Color(0x80000000),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Text(title,
                style: const TextStyle(
                    color: kFg0, fontSize: 17, fontWeight: FontWeight.w600)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: TextField(
              controller: ctrl,
              autofocus: true,
              maxLines: maxLines,
              style: const TextStyle(color: kFg0, fontSize: 16),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: kFg2, fontSize: 16),
                filled: true,
                fillColor: kBg1,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),
          const Divider(height: 1, color: kLine),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: kFg1,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const RoundedRectangleBorder(),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('取消', style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(
                  width: 1, height: 48, child: ColoredBox(color: kLine)),
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: kBrand,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const RoundedRectangleBorder(),
                  ),
                  onPressed: () {
                    if (ctrl.text.trim().isEmpty) return;
                    Navigator.of(ctx).pop(ctrl.text.trim());
                  },
                  child: Text(confirmText,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return result;
}

void weuiToast(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 15)),
      backgroundColor: kToastBg,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      duration: const Duration(seconds: 2),
    ),
  );
}

/// WeUI Cell 分割线：左缩进 72（头像 48 + 间距），只画 0.5px 的线。
Widget weuiDivider({double indent = 72}) =>
    Divider(height: 0.5, thickness: 0.5, indent: indent, color: kLine);

// ---------------- App ----------------

class WeChatCloneApp extends StatelessWidget {
  final SharedPreferences prefs;
  const WeChatCloneApp({super.key, required this.prefs});

  @override
  Widget build(BuildContext context) {
    // 刻意不用 Material3 / ColorScheme.fromSeed：默认 Material 3 会带入
    // 蓝紫主色和圆角大按钮，这正是之前“太丑 / 不像微信”的来源。
    return MaterialApp(
      title: '仿微信 Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: false,
        primaryColor: kBrand,
        scaffoldBackgroundColor: kBg0,
        colorScheme: const ColorScheme.light(
          primary: kBrand,
          surface: kBg2,
          onSurface: kFg0,
        ),
        appBarTheme: const AppBarThemeData(
          backgroundColor: kBg0,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
              color: kFg0, fontSize: 17, fontWeight: FontWeight.w600),
          iconTheme: IconThemeData(color: kFg0),
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: kFg0, fontSize: 16),
          titleMedium: TextStyle(color: kFg0, fontSize: 17),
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

  void _showSearch() async {
    final q = await weuiPromptDialog(context,
        title: '搜索', hint: '搜聊天记录 / 联系人');
    if (q == null) return;
    setState(() {
      _chatQuery = q;
      _contactQuery = q;
      _tab = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width > 700;
    final titles = ['微信', '通讯录', '发现', '我'];
    final totalUnread = _unread.values.fold(0, (a, b) => a + b);
    return Scaffold(
      backgroundColor: kBg0,
      appBar: _tab == 3
          ? null
          : AppBar(
              title: Text(titles[_tab]),
              actions: [
                IconButton(
                  icon: const Icon(Icons.search, size: 24),
                  tooltip: '搜索',
                  onPressed: _showSearch,
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline, size: 24),
                  tooltip: '发起群聊 / 添加朋友（演示）',
                  onPressed: () => weuiToast(context, '演示版：发起群聊、添加朋友暂未实现'),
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
                    border: Border(left: BorderSide(color: kLineDark)),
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
      // 微信式底部 Tab 栏：不用 BottomNavigationBar（Material 味太重），
      // 手写 #F7F7F7 底 + 0.5px 顶线，图标 26px、文字 10px，选中绿 #07C160。
      // Liquid Glass 功能层：毛玻璃 Tab 栏浮在内容之上（materials.md › Liquid Glass），
      // 内容从底下透出来，Tab 本身半透明 + 顶线，不再是一块实色板。
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              color: kBg1.withValues(alpha: 0.82),
              border: const Border(
                  top: BorderSide(color: Color(0xFFD8D8D8), width: 0.5)),
            ),
            child: SafeArea(
          top: false,
          child: SizedBox(
            height: 54,
            child: Row(
              children: [
                _tabItem(0, '微信', Icons.chat_bubble_outline, Icons.chat_bubble,
                    totalUnread),
                _tabItem(1, '通讯录', Icons.people_outline, Icons.people, 0),
                _tabItem(2, '发现', Icons.explore_outlined, Icons.explore, 0),
                _tabItem(3, '我', Icons.person_outline, Icons.person, 0),
              ],
            ),
          ),
        ),
          ),
        ),
      ),
    );
  }

  Widget _tabItem(int index, String label, IconData icon, IconData activeIcon,
      int badgeCount) {
    final selected = _tab == index;
    final color = selected ? kBrand : kTabUnselected;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(selected ? activeIcon : icon, size: 26, color: color),
                if (badgeCount > 0)
                  Positioned(
                    right: -8,
                    top: -4,
                    child: unreadBadge(badgeCount, size: 16),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight:
                        selected ? FontWeight.w600 : FontWeight.normal)),
          ],
        ),
      ),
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

  Widget _queryChip(String text, VoidCallback onClear) {
    return Container(
      color: kBg2,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
              child: Text(text,
                  style: const TextStyle(color: kFg1, fontSize: 15))),
          GestureDetector(
            onTap: onClear,
            child: const Text('清除',
                style: TextStyle(color: kBrand, fontSize: 15)),
          ),
        ],
      ),
    );
  }

  // ---------------- 微信：聊天列表 ----------------
  // 顶上是 iOS 式灰色搜索 pill；列表收进圆角 14 的白卡、带软阴影，
  // 行高约 72，头像 48 圆角 12，名字 17 加粗 / 消息 15 次要灰 / 时间 12 灰，
  // 分割线左缩进 72（头像+间距），未读红点带白边压在头像右上角。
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
        weChatSearchBar(onTap: _showSearch),
        if (_chatQuery.isNotEmpty)
          _queryChip('正在搜索“$_chatQuery”', () {
            setState(() => _chatQuery = '');
          }),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            decoration: BoxDecoration(
              color: kBg2,
              borderRadius: BorderRadius.circular(kRadiusCard),
              boxShadow: const [
                BoxShadow(
                    color: kCardShadow,
                    blurRadius: 8,
                    offset: Offset(0, 1)),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: ListView.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, __) => weuiDivider(),
              itemBuilder: (context, i) {
                final id = filtered[i];
                final c = contactById(id);
                final msgs = _convs[id]!;
                final last = msgs.last;
                final unread = _unread[id] ?? 0;
                final selected = _selectedChatId == id;
                return InkWell(
                  onTap: () => _openChat(id),
                  child: Container(
                    color: selected ? const Color(0xFFECECEC) : kBg2,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            avatar(c),
                            if (unread > 0)
                              Positioned(
                                right: -6,
                                top: -6,
                                child: unreadBadge(unread),
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(c.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: kFg0,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w600)),
                                  ),
                                  Text(fmtTime(last.time),
                                      style: const TextStyle(
                                          color: kFg2, fontSize: 12)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(last.text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: kFgSecondary, fontSize: 15)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ---------------- 通讯录 ----------------
  // 分组头：#EDEDED 底、高 28、13px 灰字左对齐；Cell 白底高 56、字号 17。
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
        weChatSearchBar(onTap: _showSearch),
        if (_contactQuery.isNotEmpty)
          _queryChip('正在搜索“$_contactQuery”', () {
            setState(() => _contactQuery = '');
          }),
        Expanded(
          child: ListView(
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                decoration: BoxDecoration(
                  color: kBg2,
                  borderRadius: BorderRadius.circular(kRadiusCard),
                  boxShadow: const [
                    BoxShadow(
                        color: kCardShadow,
                        blurRadius: 8,
                        offset: Offset(0, 1)),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _contactRow('新的朋友', Icons.person_add_alt,
                        const Color(0xFFFA9D3B), '演示：暂无新朋友请求'),
                    weuiDivider(),
                    _contactRow(
                        '群聊', Icons.group, kBrand, '演示：暂无群聊'),
                    weuiDivider(),
                    _contactRow('标签', Icons.label_outline,
                        const Color(0xFF1485EE), '演示：暂无标签'),
                    weuiDivider(),
                    _contactRow('公众号', Icons.article_outlined,
                        const Color(0xFF5FA8A0), '演示：暂无公众号'),
                  ],
                ),
              ),
              for (final letter in letters) ...[
                Container(
                  color: kBg0,
                  height: 28,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  alignment: Alignment.centerLeft,
                  child: Text(letter,
                      style:
                          const TextStyle(color: kFg1, fontSize: 13)),
                ),
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  decoration: BoxDecoration(
                    color: kBg2,
                    borderRadius: BorderRadius.circular(kRadiusCard),
                    boxShadow: const [
                      BoxShadow(
                          color: kCardShadow,
                          blurRadius: 8,
                          offset: Offset(0, 1)),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (int j = 0; j < groups[letter]!.length; j++) ...[
                        InkWell(
                          onTap: () => _openChat(groups[letter]![j].id),
                          child: Container(
                            padding:
                                const EdgeInsets.fromLTRB(16, 8, 16, 8),
                            child: Row(
                              children: [
                                avatar(groups[letter]![j], size: 42),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(groups[letter]![j].name,
                                          style: const TextStyle(
                                              color: kFg0, fontSize: 17)),
                                      if (groups[letter]![j]
                                          .signature
                                          .isNotEmpty)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 2),
                                          child: Text(
                                              groups[letter]![j].signature,
                                              style: const TextStyle(
                                                  color: kFg2,
                                                  fontSize: 13)),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (j < groups[letter]!.length - 1) weuiDivider(),
                      ],
                    ],
                  ),
                ),
              ],
              Container(
                color: kBg0,
                padding: const EdgeInsets.all(20),
                child: const Center(
                    child: Text('12 位联系人',
                        style: TextStyle(color: kFg2, fontSize: 14))),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _contactRow(
      String title, IconData icon, Color color, String toast) {
    return InkWell(
      onTap: () => weuiToast(context, toast),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            Text(title,
                style: const TextStyle(color: kFg0, fontSize: 17)),
          ],
        ),
      ),
    );
  }

  // ---------------- 发现：朋友圈 ----------------
  // 真朋友圈：顶部封面图 + 右下角大头像、名字白字；动态是头像 42、
  // 名字 LINK 蓝 #576B95、时间 12 灰；点赞/评论是 #F7F7F7 的灰底条，
  // 点赞列表和评论区同色灰底圆角 4。
  Widget _momentsFeed() {
    return ListView(
      children: [
        // 封面：品牌绿到深灰的渐变（代替照片封面）+ 右下头像名字
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: 220,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2AAE67), Color(0xFF1F6F4A), Color(0xFF4C4C4C)],
                ),
              ),
              alignment: Alignment.center,
              child: const Text('朋友圈',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w600)),
            ),
            Positioned(
              right: 16,
              bottom: -28,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('我',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          shadows: [
                            Shadow(color: Color(0x66000000), blurRadius: 4)
                          ])),
                  const SizedBox(width: 10),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: avatar(
                        const Contact('me', '我', 'W', '', kBrand),
                        size: 68),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 44),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              const Spacer(),
              GestureDetector(
                onTap: () async {
                  final text = await weuiPromptDialog(context,
                      title: '发一条朋友圈',
                      hint: '这一刻的想法…',
                      maxLines: 3,
                      confirmText: '发表');
                  if (text == null) return;
                  setState(() {
                    _moments.insert(
                        0,
                        Moment('m${DateTime.now().millisecondsSinceEpoch}',
                            'me', text, DateTime.now()));
                  });
                  _saveMoments();
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: kBrand,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('发一条',
                      style: TextStyle(color: Colors.white, fontSize: 14)),
                ),
              ),
            ],
          ),
        ),
        for (final m in _moments) _momentCard(m),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _momentCard(Moment m) {
    final author = contactById(m.authorId);
    final liked = m.likedBy.contains('我');
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(
        color: kBg2,
        borderRadius: BorderRadius.circular(kRadiusCard),
        boxShadow: const [
          BoxShadow(
              color: kCardShadow, blurRadius: 8, offset: Offset(0, 1)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          avatar(author, size: 42),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(author.name,
                    style: const TextStyle(
                        color: kLink,
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(m.text,
                    style: const TextStyle(
                        color: kFg0, fontSize: 16, height: 1.4)),
                const SizedBox(height: 6),
                Text(fmtTime(m.time),
                    style: const TextStyle(color: kFg2, fontSize: 12)),
                const SizedBox(height: 8),
                // 点赞 / 评论条：#F7F7F7 灰底，中间竖线分隔
                Container(
                  decoration: BoxDecoration(
                    color: kBg1,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _momentAction(
                        liked ? Icons.favorite : Icons.favorite_border,
                        liked ? '已赞' : '点赞',
                        liked ? kBadgeRed : kFg1,
                        () {
                          setState(() {
                            if (liked) {
                              m.likedBy.remove('我');
                            } else {
                              m.likedBy.add('我');
                            }
                          });
                          _saveMoments();
                        },
                      ),
                      const SizedBox(
                          width: 1, height: 20, child: ColoredBox(color: kLine)),
                      _momentAction(Icons.comment_outlined, '评论', kFg1,
                          () async {
                        final text = await weuiPromptDialog(context,
                            title: '评论', hint: '写下你的评论…');
                        if (text == null) return;
                        setState(() {
                          m.comments.add('我：$text');
                        });
                        _saveMoments();
                      }),
                    ],
                  ),
                ),
                if (m.likedBy.isNotEmpty || m.comments.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: kBg1,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (m.likedBy.isNotEmpty)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.favorite,
                                  size: 14, color: kLink),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(m.likedBy.join('、'),
                                    style: const TextStyle(
                                        color: kLink, fontSize: 14)),
                              ),
                            ],
                          ),
                        if (m.comments.isNotEmpty)
                          ...m.comments.map((c) => Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: RichText(
                                  text: TextSpan(
                                    style: const TextStyle(
                                        color: kFg0, fontSize: 14),
                                    children: [
                                      TextSpan(
                                          text: '${c.split('：').first}：',
                                          style: const TextStyle(color: kLink)),
                                      TextSpan(
                                          text: c
                                              .split('：')
                                              .skip(1)
                                              .join('：')),
                                    ],
                                  ),
                                ),
                              )),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _momentAction(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: color, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  // ---------------- 我 ----------------
  Widget _mePage() {
    return ListView(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          decoration: BoxDecoration(
            color: kBg2,
            borderRadius: BorderRadius.circular(kRadiusCard),
            boxShadow: const [
              BoxShadow(
                  color: kCardShadow,
                  blurRadius: 8,
                  offset: Offset(0, 1)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Row(
            children: [
              avatar(const Contact('me', '我', 'W', '', kBrand), size: 64),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('我',
                        style: TextStyle(
                            color: kFg0,
                            fontSize: 20,
                            fontWeight: FontWeight.w600)),
                    SizedBox(height: 6),
                    Text('微信号：demo_user_001',
                        style: TextStyle(color: kFg1, fontSize: 14)),
                  ],
                ),
              ),
              const Icon(Icons.qr_code, size: 26, color: kFg0),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _meSection([
          _meRow(Icons.account_balance_wallet_outlined, '服务', const Color(0xFF07C160), '钱包、支付等（演示）'),
          _meRow(Icons.star_border, '收藏', const Color(0xFFFA9D3B), '演示：暂无收藏'),
          _meRow(Icons.photo_library_outlined, '朋友圈', const Color(0xFF1485EE), '查看我的动态（演示）'),
          _meRow(Icons.credit_card_outlined, '卡包', const Color(0xFF6467F0), '演示：暂无卡券'),
          _meRow(Icons.emoji_emotions_outlined, '表情', const Color(0xFFFA9D3B), '演示：表情商店未接入'),
        ]),
        const SizedBox(height: 8),
        _meSection([
          _meRow(Icons.settings_outlined, '设置', const Color(0xFF8E8E93), '通用、账号与安全等（演示）'),
        ]),
        const Padding(
          padding: EdgeInsets.all(20),
          child: Center(
            child: Text('仿微信界面 Demo · 仅本地假数据，不接真实微信',
                style: TextStyle(color: kFg2, fontSize: 12)),
          ),
        ),
      ],
    );
  }

  Widget _meSection(List<Widget> rows) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      decoration: BoxDecoration(
        color: kBg2,
        borderRadius: BorderRadius.circular(kRadiusCard),
        boxShadow: const [
          BoxShadow(
              color: kCardShadow, blurRadius: 8, offset: Offset(0, 1)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1) weuiDivider(indent: 60),
          ],
        ],
      ),
    );
  }

  Widget _meRow(IconData icon, String title, Color color, String toast) {
    return InkWell(
      onTap: () => weuiToast(context, toast),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        height: 56,
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 14),
            Expanded(
                child: Text(title,
                    style: const TextStyle(color: kFg0, fontSize: 17))),
            const Icon(Icons.chevron_right, color: Color(0xFFC7C7CC), size: 20),
          ],
        ),
      ),
    );
  }
}

// ---------------- 聊天详情页 ----------------
// 底色 Apple 分组底 #F2F2F7；气泡发送 #95EC69、接收白底 + 软阴影，
// 圆角 18、靠头像那侧只剩 4px；时间是居中灰色小药丸，
// 每 5 分钟以上才出现一条，不在气泡里再写时间；输入栏是毛玻璃，
// 白色 pill 输入框，左语音、右表情和 +，有字出绿色圆形上箭头发送键。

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
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() {
      final has = _ctrl.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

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
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            itemCount: widget.messages.length,
            itemBuilder: (context, i) {
              final m = widget.messages[i];
              final mine = m.senderId == 'me';
              final showTime = i == 0 ||
                  m.time
                          .difference(widget.messages[i - 1].time)
                          .inMinutes
                          .abs() >
                      5;
              return Column(
                children: [
                  if (showTime)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12, top: 4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0x26000000),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(fmtChatTime(m.time),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12)),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      mainAxisAlignment: mine
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!mine) ...[
                          avatar(widget.contact, size: 40),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: mine ? kSentBubble : kRecvBubble,
                              // 接收气泡不再画死描边，改成软阴影托着，轻一点。
                              boxShadow: mine
                                  ? null
                                  : const [
                                      BoxShadow(
                                          color: kCardShadow,
                                          blurRadius: 6,
                                          offset: Offset(0, 1)),
                                    ],
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(mine
                                    ? kRadiusBubble
                                    : kRadiusBubbleTail),
                                topRight: Radius.circular(mine
                                    ? kRadiusBubbleTail
                                    : kRadiusBubble),
                                bottomLeft:
                                    const Radius.circular(kRadiusBubble),
                                bottomRight:
                                    const Radius.circular(kRadiusBubble),
                              ),
                            ),
                            child: Text(m.text,
                                style: const TextStyle(
                                    color: kFg0, fontSize: 16, height: 1.35)),
                          ),
                        ),
                        if (mine) ...[
                          const SizedBox(width: 8),
                          avatar(
                              const Contact('me', '我', 'W', '', kBrand),
                              size: 40),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        // 输入栏：和 Tab 栏一样是毛玻璃功能层，半透明 + 顶线。
        ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                color: kBg1.withValues(alpha: 0.85),
                border: const Border(
                    top: BorderSide(
                        color: Color(0xFFD8D8D8), width: 0.5)),
              ),
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                icon: const Icon(Icons.mic_none, color: kFg0, size: 26),
                onPressed: () => weuiToast(context, '演示版：语音消息暂不支持'),
              ),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  maxLines: 4,
                  minLines: 1,
                  style: const TextStyle(color: kFg0, fontSize: 16),
                  decoration: const InputDecoration(
                    hintText: '发消息…',
                    hintStyle: TextStyle(color: kFg2, fontSize: 16),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                      borderSide: BorderSide(color: Color(0xFFD9D9D9)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                      borderSide: BorderSide(color: Color(0xFFD9D9D9)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                      borderSide: BorderSide(color: Color(0xFFD9D9D9)),
                    ),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  ),
                  onSubmitted: (_) => _doSend(),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.emoji_emotions_outlined,
                    color: kFg0, size: 26),
                onPressed: () => weuiToast(context, '演示版：表情暂不支持'),
              ),
              if (_hasText)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: GestureDetector(
                    onTap: _doSend,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: kBrand,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_upward,
                          color: Colors.white, size: 18),
                    ),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(Icons.add_circle_outline,
                      color: kFg0, size: 26),
                  onPressed: () => weuiToast(context, '演示版：发图片/文件暂不支持'),
                ),
            ],
          ),
            ),
          ),
        ),
      ],
    );

    if (widget.embedded) {
      return Scaffold(
        backgroundColor: kBg0,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(widget.contact.name),
        ),
        body: body,
      );
    }
    return Scaffold(
      backgroundColor: kBg0,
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
