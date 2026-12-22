import 'dart:convert';
import 'dart:math';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kAccent = Color(0xFF5B5BD6);
const kGreen = Color(0xFF2E9E6B);
const kBlue = Color(0xFF3B82F6);
const kAmber = Color(0xFFD99A1E);
const kRed = Color(0xFFE5484D);

String dk(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String today() => dk(DateTime.now());
String uid() => Random().nextInt(1 << 30).toRadixString(36);

String inr(num n) {
  final v = n.round();
  final s = v.abs().toString();
  String out;
  if (s.length <= 3) {
    out = s;
  } else {
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    out = '${parts.join(',')},$last3';
  }
  return '${v < 0 ? '-' : ''}₹$out';
}

const verses = [
  ['فَإِنَّ مَعَ الْعُسْرِ يُسْرًا', 'Indeed, with hardship comes ease.', '94:5'],
  ['لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا', 'Allah does not burden a soul beyond its capacity.', '2:286'],
  ['وَمَن يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ', 'Whoever relies on Allah, He is enough for them.', '65:3'],
  ['أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ', 'Surely, in the remembrance of Allah hearts find peace.', '13:28'],
  ['إِنَّ اللَّهَ مَعَ الصَّابِرِينَ', 'Indeed, Allah is with the patient.', '2:153'],
  ['لَا تَقْنَطُوا مِن رَّحْمَةِ اللَّهِ', 'Do not despair of the mercy of Allah.', '39:53'],
  ['رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي', 'My Lord, expand my chest for me and ease my task for me.', '20:25-26'],
  ['وَلَا تَهِنُوا وَلَا تَحْزَنُوا', 'Do not weaken and do not grieve.', '3:139'],
  ['فَاذْكُرُونِي أَذْكُرْكُمْ', 'So remember Me, and I will remember you.', '2:152'],
  ['لَئِن شَكَرْتُمْ لَأَزِيدَنَّكُمْ', 'If you are grateful, I will surely give you more.', '14:7'],
  ['ادْعُونِي أَسْتَجِبْ لَكُمْ', 'Call upon Me, and I will respond to you.', '40:60'],
  ['وَأَن لَّيْسَ لِلْإِنسَانِ إِلَّا مَا سَعَىٰ', 'And that a person will have only what they strive for.', '53:39'],
  ['وَاسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ', 'Seek help through patience and prayer.', '2:45'],
  ['فَإِذَا عَزَمْتَ فَتَوَكَّلْ عَلَى اللَّهِ', 'Once you have decided, put your trust in Allah.', '3:159'],
  ['إِنَّ اللَّهَ مَعَ الَّذِينَ اتَّقَوا وَّالَّذِينَ هُم مُّحْسِنُونَ', 'Indeed, Allah is with those who are mindful of Him and those who do good.', '16:128'],
];

// ---------------------------------------------------------------- store
class Store extends ChangeNotifier {
  Map<String, dynamic> d = defaults();
  SharedPreferences? _p;

  static Map<String, dynamic> defaults() => {
        'name': 'Sabeel',
        'xp': 0,
        'bud': 15000,
        'lb': 0,
        'lim': {'g': 150, 'b': 200, 'r': 250},
        'cats': ['Food', 'Travel', 'Bills', 'Shopping', 'Other'],
        'habits': [
          {'id': 'h1', 'n': 'Drink water', 'e': ''},
          {'id': 'h2', 'n': 'Read 10 pages', 'e': ''},
          {'id': 'h3', 'n': 'Walk 20 minutes', 'e': ''},
        ],
        'hl': {},
        'tasks': [],
        'money': [],
        'act': {},
        'sl': {},
        'sp': {},
      };

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    final s = _p!.getString('lt1');
    if (s != null) {
      try {
        final m = jsonDecode(s) as Map<String, dynamic>;
        d = {...defaults(), ...m};
      } catch (_) {}
    }
    notifyListeners();
  }

  void save() {
    _p?.setString('lt1', jsonEncode(d));
    notifyListeners();
  }

  List get habits => d['habits'];
  List get tasks => d['tasks'];
  List get money => d['money'];
  List get cats => d['cats'];
  Map get hl => d['hl'];
  Map get act => d['act'];
  Map get sl => d['sl'];
  Map get sp => d['sp'];
  Map get lim => d['lim'];
  int get xp => (d['xp'] as num).toInt();
  num get bud => d['bud'] as num;
  int get level => xp ~/ 100 + 1;

  void aw(int n) {
    d['xp'] = max(0, xp + n);
    if (n > 0) act[today()] = 1;
  }

  int streak() {
    var x = DateTime.now();
    if (act[dk(x)] == null) x = x.subtract(const Duration(days: 1));
    var n = 0;
    while (act[dk(x)] != null) {
      n++;
      x = x.subtract(const Duration(days: 1));
    }
    return n;
  }

  int best() {
    final ks = act.keys.cast<String>().toList()..sort();
    var b = 0, c = 0;
    String? p;
    for (final k in ks) {
      if (p != null) {
        final q = DateTime.parse(p).add(const Duration(days: 1));
        c = dk(q) == k ? c + 1 : 1;
      } else {
        c = 1;
      }
      b = max(b, c);
      p = k;
    }
    return b;
  }

  num spendOn(String day) =>
      money.where((x) => x['d'] == day).fold<num>(0, (a, x) => a + (x['a'] as num));
  num spentMonth() {
    final m = today().substring(0, 7);
    return money
        .where((x) => (x['d'] as String).startsWith(m))
        .fold<num>(0, (a, x) => a + (x['a'] as num));
  }

  double dailyLimit() {
    final n = DateTime.now();
    final dl = DateTime(n.year, n.month + 1, 0).day - n.day + 1;
    return max(0, bud - spentMonth()) / dl;
  }

  int habitsDone(String day) {
    final l = (hl[day] as List?) ?? [];
    return l.where((i) => habits.any((h) => h['id'] == i)).length;
  }

  double dayP(String day) {
    final ts = tasks.where((x) {
      var c = (x['c'] as String?) ?? ((x['on'] as String?) ?? '');
      if (c.isEmpty) c = today();
      final on = (x['on'] as String?) ?? '';
      final done = x['done'] == true;
      return c.compareTo(day) <= 0 && (!done || (on.isNotEmpty && on.compareTo(day) >= 0));
    }).toList();
    final dn = ts.where((x) => x['done'] == true && x['on'] == day).length;
    final tot = habits.length + ts.length;
    return tot == 0 ? 0.0 : (habitsDone(day) + dn) / tot;
  }

  Color scol(num s) {
    if (s <= lim['g']) return kGreen;
    if (s <= lim['b']) return kBlue;
    if (s > lim['r']) return kRed;
    return kAmber;
  }

  void toggleHabit(String id) {
    final l = (hl[today()] as List?) ?? (hl[today()] = []);
    if (l.contains(id)) {
      l.remove(id);
      aw(-10);
    } else {
      l.add(id);
      aw(10);
    }
    save();
  }

  void addTask(String t) {
    tasks.add({'id': uid(), 't': t, 'done': false, 'c': today(), 'on': ''});
    save();
  }

  void toggleTask(Map x) {
    final done = x['done'] != true;
    x['done'] = done;
    x['on'] = done ? today() : '';
    aw(done ? 15 : -15);
    save();
  }

  void addSpend(num a, String cat) {
    money.add({'id': uid(), 'd': today(), 'a': a, 'c': cat});
    aw(5);
    save();
  }
}

// ---------------------------------------------------------------- app
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final st = Store();
  await st.load();
  runApp(App(st));
}

class App extends StatelessWidget {
  final Store s;
  const App(this.s, {super.key});
  @override
  Widget build(BuildContext context) {
    ThemeData t(Brightness b) => ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: kAccent, brightness: b),
          scaffoldBackgroundColor:
              b == Brightness.dark ? const Color(0xFF0D0F17) : const Color(0xFFEEF0F6),
        );
    return MaterialApp(
      title: 'Life Tracker',
      debugShowCheckedModeBanner: false,
      theme: t(Brightness.light),
      darkTheme: t(Brightness.dark),
      home: Shell(s),
    );
  }
}

class Shell extends StatefulWidget {
  final Store s;
  const Shell(this.s, {super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? [const Color(0xFF1B1B3A), const Color(0xFF0D0F17), const Color(0xFF0F1F1A)]
                : [const Color(0xFFDCDCF7), const Color(0xFFEEF0F6), const Color(0xFFDDF0E8)],
          ),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: widget.s,
            builder: (c, _) => [
              HomePage(widget.s),
              DashPage(widget.s),
              SettingsPage(widget.s),
            ][tab],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- widgets
class RectRing extends CustomPainter {
  final double p;
  final Color color;
  final Color track;
  RectRing(this.p, this.color, this.track);
  @override
  void paint(Canvas cv, Size sz) {
    const w = 3.0;
    final r = RRect.fromRectAndRadius(Offset.zero & sz, const Radius.circular(22)).deflate(w / 2);
    final path = Path()..addRRect(r);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    paint.color = track;
    cv.drawPath(path, paint);
    if (p > 0) {
      paint.color = color;
      for (final m in path.computeMetrics()) {
        cv.drawPath(m.extractPath(0, m.length * p.clamp(0.0, 1.0)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(RectRing o) => o.p != p || o.color != color || o.track != track;
}

class GCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double? ringP;
  final Color? ringColor;
  const GCard({super.key, required this.child, this.onTap, this.ringP, this.ringColor});
  @override
  Widget build(BuildContext c) {
    final dark = Theme.of(c).brightness == Brightness.dark;
    final fill = dark ? const Color(0xB320243A) : const Color(0xB3FFFFFF);
    final line = dark ? const Color(0x22FFFFFF) : const Color(0xCCFFFFFF);
    Widget body = ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: fill,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(16), child: child),
          ),
        ),
      ),
    );
    body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: line),
      ),
      child: body,
    );
    if (ringP != null) {
      body = CustomPaint(
        foregroundPainter: RectRing(ringP!, ringColor ?? kGreen, dark ? const Color(0x22FFFFFF) : const Color(0x22000000)),
        child: body,
      );
    }
    return Padding(padding: const EdgeInsets.fromLTRB(14, 14, 14, 0), child: body);
  }
}

String habLabel(Map h) => (h['e'] ?? '').toString().isEmpty ? '${h['n']}' : '${h['e']} ${h['n']}';

Widget heading(String t, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Expanded(child: Text(t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey))),
        if (trailing != null) trailing,
      ]),
    );

String greeting() {
  final h = DateTime.now().hour;
  return h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening';
}

Widget inset(BuildContext c, Widget child, {EdgeInsets? pad}) {
  final dark = Theme.of(c).brightness == Brightness.dark;
  return Container(
    width: double.infinity,
    padding: pad ?? const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: dark ? const Color(0x22FFFFFF) : const Color(0x14000000),
      borderRadius: BorderRadius.circular(14),
    ),
    child: child,
  );
}

// ---------------------------------------------------------------- home
class HomePage extends StatelessWidget {
  final Store s;
  const HomePage(this.s, {super.key});
  @override
  Widget build(BuildContext c) {
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      TopCard(s),
      TodoCard(s),
      SpendCard(s),
      HabitsCard(s),
      SleepCard(s),
    ]);
  }
}

class TopCard extends StatefulWidget {
  final Store s;
  const TopCard(this.s, {super.key});
  @override
  State<TopCard> createState() => _TopCardState();
}

class _TopCardState extends State<TopCard> {
  int v = Random().nextInt(verses.length);

  void showDay(BuildContext c, String day) {
    final s = widget.s;
    final done = s.habits.where((h) => ((s.hl[day] as List?) ?? []).contains(h['id'])).toList();
    final miss = s.habits.where((h) => !((s.hl[day] as List?) ?? []).contains(h['id'])).toList();
    final spends = s.money.where((x) => x['d'] == day).toList();
    final byCat = <String, num>{};
    for (final x in spends) {
      byCat[x['c']] = (byCat[x['c']] ?? 0) + (x['a'] as num);
    }
    final tk = s.tasks.where((x) => x['done'] == true && x['on'] == day).length;
    String names(List l) => l.map((h) => h['n']).join(', ');
    Widget row(String a, String b) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [Expanded(child: Text(a)), Text(b, style: const TextStyle(fontWeight: FontWeight.w700))]),
        );
    showModalBottomSheet(
      context: c,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(day, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          row('Habits done', '${done.length}/${s.habits.length}'),
          if (done.isNotEmpty) Text(names(done), style: const TextStyle(color: Colors.grey)),
          row('Missed', '${miss.length}'),
          if (miss.isNotEmpty) Text(names(miss), style: const TextStyle(color: Colors.grey)),
          row('To-dos done', '$tk'),
          row('Spent', inr(s.spendOn(day))),
          for (final e in byCat.entries) row('   ${e.key}', inr(e.value)),
          row('Sleep', s.sl[day] != null ? '${s.sl[day]} h' : '-'),
          row('Steps', s.sp[day] != null ? '${s.sp[day]}' : '-'),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final s = widget.s;
    final t = today();
    final now = DateTime.now();
    final lead = DateTime(now.year, now.month, 1).weekday % 7;
    final days = DateTime(now.year, now.month + 1, 0).day;
    final td = s.spendOn(t);
    final lim = s.dailyLimit();
    final left = s.bud - s.spentMonth();
    final dl = DateTime(now.year, now.month + 1, 0).day - now.day + 1;
    final track = Theme.of(c).brightness == Brightness.dark ? const Color(0x33FFFFFF) : const Color(0x22000000);
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

    Widget cell(int n) {
      final key = dk(DateTime(now.year, now.month, n));
      final fu = key.compareTo(t) > 0;
      final isT = key == t;
      return Opacity(
        opacity: fu ? 0.35 : 1,
        child: GestureDetector(
          onTap: fu ? null : () => showDay(c, key),
          child: AspectRatio(
            aspectRatio: 1,
            child: Padding(
              padding: const EdgeInsets.all(1),
              child: Stack(fit: StackFit.expand, children: [
                CircularProgressIndicator(
                  value: fu ? 0.0 : s.dayP(key),
                  strokeWidth: 2,
                  color: s.scol(s.spendOn(key)),
                  backgroundColor: track,
                ),
                FractionallySizedBox(
                  widthFactor: 0.7,
                  heightFactor: 0.7,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: isT ? kAccent : null, shape: BoxShape.circle),
                    child: Center(
                      child: Text('$n', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w600, color: isT ? Colors.white : null)),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox(),
      for (var n = 1; n <= days; n++) cell(n),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox());
    }
    final calRows = <Widget>[
      for (var r = 0; r < cells.length; r += 7)
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(children: [for (final w in cells.sublist(r, r + 7)) Expanded(child: w)]),
        ),
    ];

    return GCard(
      ringP: s.dayP(t),
      ringColor: s.scol(td),
      child: Column(children: [
        Row(children: [
          const Icon(Icons.checklist_rtl_rounded, color: kAccent, size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text(greeting(), style: const TextStyle(fontWeight: FontWeight.w600))),
          Text('${months[now.month - 1]} ${now.year}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ]),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              flex: 51,
              child: Column(children: [
                inset(
                  c,
                  Column(children: [
                    const Text('Daily spend limit', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    Text(inr(lim), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: left < 0 ? kRed : null)),
                    Text(left >= 0 ? '${inr(left)} left · $dl day${dl == 1 ? '' : 's'}' : 'Over budget by ${inr(-left)}',
                        style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  ]),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => v = (v + 1 + Random().nextInt(verses.length - 1)) % verses.length),
                    child: inset(
                      c,
                      Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(verses[v][0], textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, height: 1.8)),
                          const SizedBox(height: 4),
                          Text(verses[v][1], textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                          Text('Quran ${verses[v][2]}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 49,
              child: inset(
                c,
                Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Row(children: [
                      for (final w in 'SMTWTFS'.split(''))
                        Expanded(child: Center(child: Text(w, style: const TextStyle(fontSize: 8, color: Colors.grey)))),
                    ]),
                    const SizedBox(height: 4),
                    ...calRows,
                  ]),
                ),
                pad: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class TodoCard extends StatefulWidget {
  final Store s;
  const TodoCard(this.s, {super.key});
  @override
  State<TodoCard> createState() => _TodoCardState();
}

class _TodoCardState extends State<TodoCard> {
  bool adding = false;
  int sel = 0;
  final ctl = TextEditingController();

  void add() {
    final t = ctl.text.trim();
    if (t.isEmpty) return;
    widget.s.addTask(t);
    ctl.clear();
    setState(() => adding = false);
  }

  void confirmDelete(Map x) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this to-do?'),
        content: Text(x['t']),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              widget.s.tasks.remove(x);
              widget.s.save();
              Navigator.pop(c);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final s = widget.s;
    final t = today();
    final items = s.tasks.where((x) => x['done'] != true || x['on'] == t).toList();
    final n = items.length;
    final rows = n >= 3 ? 5 : (n == 2 ? 3 : 1);
    return GCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        heading('To-dos',
            trailing: IconButton.filledTonal(
              onPressed: () => setState(() => adding = !adding),
              icon: Icon(adding ? Icons.close : Icons.add),
            )),
        if (adding)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(child: TextField(controller: ctl, autofocus: true, decoration: const InputDecoration(hintText: 'New to-do', border: OutlineInputBorder()), onSubmitted: (_) => add())),
              const SizedBox(width: 8),
              FilledButton(onPressed: add, child: const Text('Add')),
            ]),
          ),
        if (n == 0)
          const Padding(padding: EdgeInsets.all(8), child: Text('Nothing here. Tap + to add a to-do.', style: TextStyle(color: Colors.grey)))
        else
          SizedBox(
            height: rows * 44.0,
            child: ListWheelScrollView.useDelegate(
              itemExtent: 44,
              diameterRatio: 2.4,
              perspective: 0.003,
              physics: const FixedExtentScrollPhysics(),
              onSelectedItemChanged: (i) => setState(() => sel = i % n),
              childDelegate: ListWheelChildLoopingListDelegate(children: [
                for (var i = 0; i < n; i++)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => s.toggleTask(items[i]),
                    onLongPress: () => confirmDelete(items[i]),
                    child: Center(
                      child: Text(
                        items[i]['t'],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: i == sel % n ? 18 : 15,
                          fontWeight: i == sel % n ? FontWeight.w800 : FontWeight.w500,
                          decoration: items[i]['done'] == true ? TextDecoration.lineThrough : null,
                          color: items[i]['done'] == true ? Colors.grey : null,
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
      ]),
    );
  }
}

class SpendCard extends StatelessWidget {
  final Store s;
  const SpendCard(this.s, {super.key});
  @override
  Widget build(BuildContext c) {
    final ex = s.spentMonth();
    final pc = s.bud > 0 ? ex / s.bud : 0.0;
    final td = s.spendOn(today());
    final lim = s.dailyLimit();
    final cs = <String, num>{for (final k in s.cats) k as String: 0};
    final m = today().substring(0, 7);
    for (final x in s.money.where((x) => (x['d'] as String).startsWith(m))) {
      cs[x['c']] = (cs[x['c']] ?? 0) + (x['a'] as num);
    }
    return GCard(
      onTap: () => showModalBottomSheet(
        context: c,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => SpendSheet(s),
      ),
      child: Row(children: [
        Expanded(
          flex: 38,
          child: Column(children: [
            SizedBox(
              width: 84,
              height: 84,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: pc.clamp(0.0, 1.0).toDouble(),
                    strokeWidth: 7,
                    color: ex > s.bud ? kRed : kGreen,
                    backgroundColor: const Color(0x22808080),
                  ),
                ),
                Text('${(pc * 100).round()}%', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ]),
            ),
            const SizedBox(height: 8),
            Text('${inr(td)} / ${inr(lim)}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: td > lim ? kRed : null)),
            const Text('today / daily limit', style: TextStyle(fontSize: 10, color: Colors.grey)),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 62,
          child: Column(children: [
            for (final e in cs.entries)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0x22808080)))),
                child: Row(children: [Expanded(child: Text(e.key)), Text(inr(e.value), style: const TextStyle(fontWeight: FontWeight.w700))]),
              ),
          ]),
        ),
      ]),
    );
  }
}

class SpendSheet extends StatefulWidget {
  final Store s;
  const SpendSheet(this.s, {super.key});
  @override
  State<SpendSheet> createState() => _SpendSheetState();
}

class _SpendSheetState extends State<SpendSheet> {
  final amt = TextEditingController();
  String? cat;
  @override
  Widget build(BuildContext c) {
    final s = widget.s;
    cat ??= s.cats.isNotEmpty ? s.cats.first as String : 'Other';
    return ListenableBuilder(
      listenable: s,
      builder: (c, _) {
        final td = s.money.where((x) => x['d'] == today()).toList();
        final g = <String, List>{};
        for (final x in td) {
          g.putIfAbsent(x['c'], () => []).add(x);
        }
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(c).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Today’s spends', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(controller: amt, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(prefixText: '₹ ', hintText: 'Amount', border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: s.cats.contains(cat) ? cat : null,
                  items: [for (final k in s.cats) DropdownMenuItem(value: k as String, child: Text(k))],
                  onChanged: (v) => setState(() => cat = v),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final a = double.tryParse(amt.text.trim());
                    if (a == null || a <= 0 || cat == null) return;
                    s.addSpend(a, cat!);
                    amt.clear();
                  },
                  child: const Text('Add'),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [const Expanded(child: Text('Total today', style: TextStyle(fontWeight: FontWeight.w700))), Text(inr(s.spendOn(today())), style: const TextStyle(fontWeight: FontWeight.w700))]),
              if (g.isEmpty) const Padding(padding: EdgeInsets.only(top: 10), child: Text('No spends today.', style: TextStyle(color: Colors.grey))),
              for (final e in g.entries) ...[
                const Divider(),
                Row(children: [Expanded(child: Text(e.key)), Text(inr(e.value.fold<num>(0, (a, x) => a + (x['a'] as num))), style: const TextStyle(fontWeight: FontWeight.w700))]),
                for (final x in e.value)
                  Row(children: [
                    Expanded(child: Padding(padding: const EdgeInsets.only(left: 12), child: Text(inr(x['a']), style: const TextStyle(fontSize: 12, color: Colors.grey)))),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () {
                        s.money.remove(x);
                        s.save();
                      },
                    ),
                  ]),
              ],
            ]),
          ),
        );
      },
    );
  }
}

class HabitsCard extends StatelessWidget {
  final Store s;
  const HabitsCard(this.s, {super.key});
  @override
  Widget build(BuildContext c) {
    final t = today();
    final ds = (s.hl[t] as List?) ?? [];
    return GCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        heading('Habits', trailing: Text('${s.habitsDone(t)}/${s.habits.length}', style: const TextStyle(color: Colors.grey))),
        if (s.habits.isEmpty) const Text('Add habits in Settings.', style: TextStyle(color: Colors.grey)),
        for (final h in s.habits)
          InkWell(
            onTap: () => s.toggleHabit(h['id']),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                Icon(ds.contains(h['id']) ? Icons.check_circle : Icons.circle_outlined, color: ds.contains(h['id']) ? kAccent : Colors.grey),
                const SizedBox(width: 12),
                Expanded(child: Text(habLabel(h), style: const TextStyle(fontSize: 16))),
              ]),
            ),
          ),
      ]),
    );
  }
}

class SleepCard extends StatefulWidget {
  final Store s;
  const SleepCard(this.s, {super.key});
  @override
  State<SleepCard> createState() => _SleepCardState();
}

class _SleepCardState extends State<SleepCard> {
  late final TextEditingController sl;
  late final TextEditingController sp;
  @override
  void initState() {
    super.initState();
    final t = today();
    sl = TextEditingController(text: widget.s.sl[t]?.toString() ?? '');
    sp = TextEditingController(text: widget.s.sp[t]?.toString() ?? '');
  }

  @override
  Widget build(BuildContext c) {
    final s = widget.s;
    return GCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        heading('Sleep and steps'),
        Row(children: [
          Expanded(child: TextField(controller: sl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Last night’s sleep (hours)', border: OutlineInputBorder()))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: sp, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Steps today', border: OutlineInputBorder()))),
        ]),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () {
            final t = today();
            final h = double.tryParse(sl.text.trim());
            final n = int.tryParse(sp.text.trim());
            if ((h == null || h <= 0) && (n == null || n <= 0)) return;
            if (h != null && h > 0) {
              if (s.sl[t] == null) s.aw(5);
              s.sl[t] = min(h, 24.0);
            }
            if (n != null && n > 0) {
              if (s.sp[t] == null) s.aw(5);
              s.sp[t] = n;
            }
            s.save();
            ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Saved')));
          },
          child: const Text('Save'),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- dashboard
class DashPage extends StatefulWidget {
  final Store s;
  const DashPage(this.s, {super.key});
  @override
  State<DashPage> createState() => _DashPageState();
}

class _DashPageState extends State<DashPage> {
  bool month = true;

  List<String> range() {
    final now = DateTime.now();
    DateTime start;
    if (month) {
      start = DateTime(now.year, now.month, 1);
    } else {
      final s = widget.s;
      final ks = <String>[
        ...s.act.keys.cast<String>(),
        ...s.hl.keys.cast<String>(),
        ...s.sl.keys.cast<String>(),
        ...s.sp.keys.cast<String>(),
        ...s.money.map((x) => x['d'] as String),
      ]..sort();
      start = ks.isEmpty ? now : DateTime.parse(ks.first);
    }
    final out = <String>[];
    var d = DateTime(start.year, start.month, start.day);
    final end = DateTime(now.year, now.month, now.day);
    while (!d.isAfter(end)) {
      out.add(dk(d));
      d = d.add(const Duration(days: 1));
    }
    return out;
  }

  @override
  Widget build(BuildContext c) {
    final s = widget.s;
    final ds = range();
    final st = ds.toSet();
    final n = max(ds.length, 1);
    final mo = s.money.where((x) => st.contains(x['d'])).toList();
    final ex = mo.fold<num>(0, (a, x) => a + (x['a'] as num));
    final cs = <String, num>{};
    for (final x in mo) {
      cs[x['c']] = (cs[x['c']] ?? 0) + (x['a'] as num);
    }
    final cmax = cs.values.fold<num>(1, (a, b) => max(a, b));
    final hd = [
      for (final h in s.habits) MapEntry(h, ds.where((d) => ((s.hl[d] as List?) ?? []).contains(h['id'])).length)
    ];
    final hp = s.habits.isEmpty ? 0 : (hd.fold<int>(0, (a, e) => a + e.value) / (s.habits.length * n) * 100).round();
    final tdn = s.tasks.where((x) => x['done'] == true && st.contains(x['on'])).length;
    double avg(Iterable<num> v) => v.isEmpty ? 0.0 : v.fold<num>(0, (a, b) => a + b) / v.length;
    final sv = avg(ds.map((d) => s.sl[d]).whereType<num>().where((x) => x > 0));
    final pv = avg(ds.map((d) => s.sp[d]).whereType<num>().where((x) => x > 0));
    final pc = s.bud > 0 ? ex / s.bud : 0.0;

    Widget stat(String b, String l) => Expanded(child: inset(c, Column(children: [Text(b, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)), Text(l, style: const TextStyle(fontSize: 11, color: Colors.grey))])));

    final badges = <List>[
      ['First step', s.xp > 0],
      ['3-day streak', s.best() >= 3],
      ['7-day streak', s.best() >= 7],
      ['30-day streak', s.best() >= 30],
      ['10 to-dos done', s.tasks.where((x) => x['done'] == true).length >= 10],
      ['Under budget', s.spentMonth() > 0 && s.spentMonth() <= s.bud],
      ['Perfect habit day', s.habits.isNotEmpty && s.hl.keys.any((d) => s.habitsDone(d as String) >= s.habits.length)],
      ['Level 5', s.level >= 5],
    ];

    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      GCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Level ${s.level}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kAccent)),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: (s.xp % 100) / 100, minHeight: 6, borderRadius: BorderRadius.circular(4)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('${s.xp} XP'), Text('${s.streak()} day streak · best ${s.best()}')]),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
        child: SegmentedButton<bool>(
          segments: const [ButtonSegment(value: true, label: Text('This month')), ButtonSegment(value: false, label: Text('Overall'))],
          selected: {month},
          onSelectionChanged: (v) => setState(() => month = v.first),
        ),
      ),
      GCard(
        child: Column(children: [
          Row(children: [stat('$hp%', 'Habits done'), const SizedBox(width: 10), stat('$tdn', 'To-dos done')]),
          const SizedBox(height: 10),
          Row(children: [stat(sv > 0 ? '${sv.toStringAsFixed(1)} h' : '-', 'Avg sleep'), const SizedBox(width: 10), stat(pv > 0 ? '${pv.round()}' : '-', 'Avg steps')]),
        ]),
      ),
      GCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading('Spending'),
          if (month)
            Row(children: [
              SizedBox(
                width: 84,
                height: 84,
                child: Stack(alignment: Alignment.center, children: [
                  SizedBox.expand(child: CircularProgressIndicator(value: pc.clamp(0.0, 1.0).toDouble(), strokeWidth: 7, color: ex > s.bud ? kRed : kGreen, backgroundColor: const Color(0x22808080))),
                  Text('${(pc * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(width: 16),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(inr(ex), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                Text('of ${inr(s.bud)} budget', style: const TextStyle(color: Colors.grey)),
              ]),
            ])
          else
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(inr(ex), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              Text('${inr(ex / n)} per day', style: const TextStyle(color: Colors.grey)),
            ]),
          const SizedBox(height: 8),
          for (final e in (cs.entries.toList()..sort((a, b) => b.value.compareTo(a.value))))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                Row(children: [Expanded(child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600))), Text(inr(e.value))]),
                const SizedBox(height: 4),
                LinearProgressIndicator(value: (e.value / cmax).toDouble(), minHeight: 6, borderRadius: BorderRadius.circular(4)),
              ]),
            ),
        ]),
      ),
      GCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading('Habits'),
          if (hd.isEmpty) const Text('No habits yet.', style: TextStyle(color: Colors.grey)),
          for (final e in hd)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                Row(children: [Expanded(child: Text(e.key['n'], style: const TextStyle(fontWeight: FontWeight.w600))), Text('${e.value}/$n days', style: const TextStyle(color: Colors.grey))]),
                const SizedBox(height: 4),
                LinearProgressIndicator(value: e.value / n, minHeight: 6, borderRadius: BorderRadius.circular(4)),
              ]),
            ),
        ]),
      ),
      GCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading('Badges', trailing: Text('${badges.where((b) => b[1] == true).length}/${badges.length}', style: const TextStyle(color: Colors.grey))),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final b in badges)
              Opacity(
                opacity: b[1] == true ? 1 : 0.35,
                child: Chip(avatar: Icon(b[1] == true ? Icons.emoji_events : Icons.lock_outline, size: 16), label: Text(b[0] as String)),
              ),
          ]),
        ]),
      ),
    ]);
  }
}

// ---------------------------------------------------------------- settings
class SettingsPage extends StatefulWidget {
  final Store s;
  const SettingsPage(this.s, {super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final name = TextEditingController(text: widget.s.d['name']);
  late final bud = TextEditingController(text: '${widget.s.bud}');
  late final lg = TextEditingController(text: '${widget.s.lim['g']}');
  late final lb = TextEditingController(text: '${widget.s.lim['b']}');
  late final lr = TextEditingController(text: '${widget.s.lim['r']}');
  final nh = TextEditingController();
  final ne = TextEditingController();
  final nc = TextEditingController();
  bool reset = false;

  void snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext c) {
    final s = widget.s;
    InputDecoration dec(String l) => InputDecoration(labelText: l, border: const OutlineInputBorder());
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      GCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading('Profile'),
          TextField(controller: name, decoration: dec('Your name')),
          const SizedBox(height: 10),
          TextField(controller: bud, keyboardType: TextInputType.number, decoration: dec('Monthly budget (₹)')),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () {
              s.d['name'] = name.text.trim().isEmpty ? 'Friend' : name.text.trim();
              s.d['bud'] = max(0, double.tryParse(bud.text.trim()) ?? 0);
              s.save();
              snack('Saved');
            },
            child: const Text('Save'),
          ),
        ]),
      ),
      GCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading('Calendar colours (spend per day)'),
          TextField(controller: lg, keyboardType: TextInputType.number, decoration: dec('Green up to (₹)')),
          const SizedBox(height: 10),
          TextField(controller: lb, keyboardType: TextInputType.number, decoration: dec('Blue up to (₹)')),
          const SizedBox(height: 10),
          TextField(controller: lr, keyboardType: TextInputType.number, decoration: dec('Red above (₹)')),
          const Padding(padding: EdgeInsets.only(top: 6), child: Text('Spends between blue and red show yellow.', style: TextStyle(fontSize: 12, color: Colors.grey))),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () {
              final g = double.tryParse(lg.text.trim());
              final b = double.tryParse(lb.text.trim());
              final r = double.tryParse(lr.text.trim());
              if (g == null || b == null || r == null || !(g >= 0 && b >= g && r >= b)) {
                snack('Limits must rise: green, blue, red');
                return;
              }
              s.d['lim'] = {'g': g, 'b': b, 'r': r};
              s.save();
              snack('Saved');
            },
            child: const Text('Save colours'),
          ),
        ]),
      ),
      GCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading('Habits'),
          for (var i = 0; i < s.habits.length; i++)
            Row(children: [
              Expanded(child: Text(habLabel(s.habits[i]))),
              IconButton(icon: const Icon(Icons.close), onPressed: () { s.habits.removeAt(i); s.save(); }),
            ]),
          Row(children: [
            SizedBox(width: 64, child: TextField(controller: ne, decoration: const InputDecoration(hintText: 'Icon', border: OutlineInputBorder()))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: nh, decoration: const InputDecoration(hintText: 'New habit', border: OutlineInputBorder()))),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () {
                if (nh.text.trim().isEmpty) return;
                s.habits.add({'id': uid(), 'n': nh.text.trim(), 'e': ne.text.trim()});
                nh.clear();
                ne.clear();
                s.save();
              },
              child: const Text('Add'),
            ),
          ]),
        ]),
      ),
      GCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading('Spend categories'),
          for (var i = 0; i < s.cats.length; i++)
            Row(children: [
              Expanded(child: Text(s.cats[i])),
              IconButton(icon: const Icon(Icons.close), onPressed: () { if (s.cats.length > 1) { s.cats.removeAt(i); s.save(); } }),
            ]),
          Row(children: [
            Expanded(child: TextField(controller: nc, decoration: const InputDecoration(hintText: 'New category', border: OutlineInputBorder()))),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () {
                final t = nc.text.trim();
                if (t.isEmpty || s.cats.contains(t)) return;
                s.cats.add(t);
                nc.clear();
                s.save();
              },
              child: const Text('Add'),
            ),
          ]),
        ]),
      ),
      GCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading('Backup'),
          const Text('Copy your data, paste it into a note or Drive file to keep it safe. Restore pastes it back.', style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: FilledButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: jsonEncode(s.d)));
                  s.d['lb'] = DateTime.now().millisecondsSinceEpoch;
                  s.save();
                  snack('Backup copied');
                },
                child: const Text('Copy backup'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.tonal(
                onPressed: () async {
                  final t = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
                  try {
                    final m = jsonDecode(t ?? '') as Map<String, dynamic>;
                    if (m['habits'] is! List) throw 'bad';
                    s.d = {...Store.defaults(), ...m};
                    s.save();
                    snack('Backup restored');
                  } catch (_) {
                    snack('Clipboard has no valid backup');
                  }
                },
                child: const Text('Restore'),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () {
              if (!reset) {
                setState(() => reset = true);
                return;
              }
              s.d = Store.defaults();
              s.save();
              setState(() => reset = false);
              snack('All data erased');
            },
            child: Text(reset ? 'Tap again to erase everything' : 'Reset all data'),
          ),
        ]),
      ),
    ]);
  }
}
