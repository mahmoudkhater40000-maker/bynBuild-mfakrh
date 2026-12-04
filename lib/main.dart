import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const pkgs = <List<Object>>[
  ['20 جيجا', 300],
  ['25 جيجا', 350],
  ['30 جيجا', 400],
  ['35 جيجا', 450],
  ['40 جيجا', 480],
  ['50 جيجا', 500],
  ['60 جيجا', 550],
  ['70 جيجا', 600],
  ['80 جيجا', 650],
];
const days = [7, 11, 25];
const green = Color(0xFF2E9E50);

String norm(String s) {
  const a = '٠١٢٣٤٥٦٧٨٩';
  var r = s;
  for (var i = 0; i < 10; i++) {
    r = r.replaceAll(a[i], '$i');
  }
  return r.toLowerCase();
}

String fmt(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

class Sub {
  String id, name, phone, pkg;
  int price, day;
  bool paid;
  Sub(this.id, this.name, this.phone, this.pkg, this.price, this.day,
      [this.paid = false]);
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'pkg': pkg,
        'price': price,
        'day': day,
        'paid': paid
      };
  factory Sub.fromJson(Map<String, dynamic> j) => Sub(j['id'], j['name'],
      j['phone'], j['pkg'], j['price'], j['day'], j['paid'] ?? false);
}

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'المفكره',
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF3F51B5),
          scaffoldBackgroundColor: const Color(0xFFF3F5F9),
        ),
        builder: (c, w) =>
            Directionality(textDirection: TextDirection.rtl, child: w!),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<Sub> subs = [];
  bool loading = true;
  int day = 7;
  int addPkg = 0;
  final search = TextEditingController();
  final nameC = TextEditingController();
  final phoneC = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString('subs');
      if (s != null) {
        subs = (jsonDecode(s) as List)
            .map((e) => Sub.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {
      _msg('تعذر تحميل البيانات المحفوظة');
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('subs', jsonEncode(subs.map((e) => e.toJson()).toList()));
    } catch (_) {
      _msg('تعذر حفظ البيانات');
    }
  }

  void _msg(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  void _change(VoidCallback f) {
    setState(f);
    _save();
  }

  int _total(Iterable<Sub> l) =>
      l.where((s) => !s.paid).fold(0, (a, s) => a + s.price);

  void _add() {
    final n = nameC.text.trim(), ph = phoneC.text.trim();
    if (n.isEmpty) return _msg('اكتب الاسم');
    if (ph.length < 3) return _msg('اكتب رقم التلفون');
    final p = pkgs[addPkg];
    _change(() {
      subs.add(Sub(DateTime.now().microsecondsSinceEpoch.toString(), n, ph,
          p[0] as String, p[1] as int, day));
    });
    nameC.clear();
    phoneC.clear();
    FocusScope.of(context).unfocus();
  }

  void _edit(Sub s) {
    String pk = pkgs.any((p) => p[0] == s.pkg) ? s.pkg : pkgs[0][0] as String;
    final pc = TextEditingController(text: s.price.toString());
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('تعديل الاشتراك'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: pk,
              isExpanded: true,
              decoration: const InputDecoration(
                  labelText: 'الباقة', border: OutlineInputBorder()),
              items: pkgs
                  .map((p) => DropdownMenuItem(
                      value: p[0] as String,
                      child: Text('${p[0]} - ${p[1]} ج')))
                  .toList(),
              onChanged: (v) => set(() {
                pk = v!;
                pc.text = pkgs.firstWhere((p) => p[0] == v)[1].toString();
              }),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pc,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                  labelText: 'السعر (ج)', border: OutlineInputBorder()),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                final v = int.tryParse(norm(pc.text));
                if (v == null || v <= 0) {
                  _msg('اكتب سعرًا صحيحًا');
                  return;
                }
                _change(() {
                  s.pkg = pk;
                  s.price = v;
                });
                Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pageAll = subs.where((s) => s.day == day).toList();
    final q = norm(search.text.trim());
    final list = q.isEmpty
        ? pageAll
        : pageAll
            .where((s) => norm('${s.name} ${s.phone} ${s.pkg} ${s.price}').contains(q))
            .toList();

    return Scaffold(
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: SizedBox(
                    height: 40,
                    child: TextField(
                      controller: search,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'بحث بالاسم أو الباقة أو السعر أو الرقم',
                        hintStyle: const TextStyle(fontSize: 13),
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: search.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () => setState(search.clear)),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: EdgeInsets.zero,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [cs.primary, cs.primary.withOpacity(.75)]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('المطلوب - يوم $day',
                              style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          Text('${fmt(_total(pageAll))} ج',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold)),
                        ]),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(12)),
                          child: Text('${pageAll.length} مشترك',
                              style: const TextStyle(color: Colors.white, fontSize: 13)),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white30, height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('الإجمالي الكلي لكل الأيام',
                            style: TextStyle(color: Colors.white70, fontSize: 12)),
                        Text('${fmt(_total(subs))} ج',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Row(
                    children: days.map((d) {
                      final sel = d == day;
                      final c = subs.where((s) => s.day == d).length;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => day = d),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: sel ? cs.primary : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('يوم $d',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: sel ? Colors.white : Colors.black87)),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: sel ? Colors.white : cs.primary,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text('$c',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: sel ? cs.primary : Colors.white)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? Center(
                          child: Text(
                              pageAll.isEmpty ? 'لا يوجد مشتركون في هذا اليوم' : 'لا توجد نتائج',
                              style: const TextStyle(color: Colors.black45)))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                          itemCount: list.length,
                          itemBuilder: (_, i) => _card(list[i]),
                        ),
                ),
                _addBox(cs),
              ]),
      ),
    );
  }

  Widget _icon(IconData i, Color c, VoidCallback f, String tip) => IconButton(
        icon: Icon(i, color: c, size: 22),
        tooltip: tip,
        onPressed: f,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        visualDensity: VisualDensity.compact,
      );

  Widget _card(Sub s) {
    final paid = s.paid;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: paid ? const Color(0xFFE3F5E8) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: paid ? green : Colors.transparent, width: 1.2),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.phone,
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(s.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(s.pkg, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ]),
        ),
        Text('${fmt(s.price)} ج',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: paid ? green : Colors.black87,
              decoration: paid ? TextDecoration.lineThrough : null,
              decorationThickness: 2,
            )),
        const SizedBox(width: 2),
        _icon(Icons.check_circle, paid ? green : Colors.black38,
            () => _change(() => s.paid = !s.paid), 'تم الدفع'),
        _icon(Icons.edit, Colors.blueGrey, () => _edit(s), 'تعديل'),
        _icon(Icons.delete, Colors.redAccent,
            () => _change(() => subs.removeWhere((e) => e.id == s.id)), 'حذف'),
      ]),
    );
  }

  InputDecoration _dec(String h) => InputDecoration(
        hintText: h,
        hintStyle: const TextStyle(fontSize: 13),
        isDense: true,
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      );

  Widget _addBox(ColorScheme cs) => Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Align(
            alignment: Alignment.centerRight,
            child: Text('الإضافة إلى: يوم $day',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.bold, color: cs.primary)),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black26),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              Expanded(
                flex: 5,
                child: TextField(
                  controller: nameC,
                  textInputAction: TextInputAction.next,
                  decoration: _dec('الاسم'),
                ),
              ),
              Container(width: 1, height: 24, color: Colors.black26),
              Expanded(
                flex: 4,
                child: TextField(
                  controller: phoneC,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(15)
                  ],
                  decoration: _dec('رقم التلفون'),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black26),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: addPkg,
                    isExpanded: true,
                    isDense: true,
                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                    items: [
                      for (var i = 0; i < pkgs.length; i++)
                        DropdownMenuItem(
                            value: i, child: Text('${pkgs[i][0]} - ${pkgs[i][1]} ج'))
                    ],
                    onChanged: (v) => setState(() => addPkg = v!),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 40,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: green),
                onPressed: _add,
                icon: const Icon(Icons.add, size: 20),
                label: const Text('إضافة'),
              ),
            ),
          ]),
        ]),
      );
}
