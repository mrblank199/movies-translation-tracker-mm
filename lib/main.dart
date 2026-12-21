import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'export_file.dart';
import 'export_table_png.dart';

const supabaseUrl = 'https://jufjdqtfabtanqtnigpb.supabase.co';
const supabasePublishableKey = 'sb_publishable_PCildOEbdqWmO-HLg_NX3A_4OuJBaNT';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );
  runApp(const TrackerApp());
}

class TrackerApp extends StatelessWidget {
  const TrackerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'ဇာတ်ကားဘာသာပြန် စာရင်း',
    locale: const Locale('my'),
    supportedLocales: const [Locale('my'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4169A1)),
      scaffoldBackgroundColor: const Color(0xFFF4F7FC)),
    home: const WeeklyPage(),
  );
}

class WeeklyPage extends StatefulWidget {
  const WeeklyPage({super.key});
  @override
  State<WeeklyPage> createState() => _WeeklyPageState();
}

class _WeeklyPageState extends State<WeeklyPage> {
  final db = Supabase.instance.client;
  DateTime rangeStart = _monday(DateTime.now());
  DateTime rangeEnd = _monday(DateTime.now()).add(const Duration(days: 6));
  List<Map<String, dynamic>> entries = [];
  double rate = 10;
  bool loading = true, exporting = false, exportingPng = false;
  String? error;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _monday(DateTime d) {
    final x = _day(d);
    return x.subtract(Duration(days: x.weekday - DateTime.monday));
  }
  Duration get selectedRangeLength => rangeEnd.difference(rangeStart) + const Duration(days: 1);
  String iso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  String money(num n) => n.toStringAsFixed(0);
  num get weeklyTotal => entries.fold<num>(0, (s, e) => s + (num.tryParse('${e['fee']}') ?? 0));

  @override
  void initState() { super.initState(); _initialize(); }

  Future<void> _initialize() async { await _loadRate(); await _loadWeek(); }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _loadRate() async {
    try {
      final row = await db.from('app_settings').select('rate_per_line').eq('id', 1).maybeSingle();
      if (row != null && mounted) setState(() => rate = (num.tryParse('${row['rate_per_line']}') ?? 10).toDouble());
    } catch (e) { message('တစ်ကြောင်းနှုန်း ရယူ၍မရပါ။ $e'); }
  }

  Future<void> _loadWeek() async {
    setState(() { loading = true; error = null; });
    try {
      final rows = await db.from('movie_translations')
        .select('id,entry_date,movie_name,lines_count,fee,trans_name,created_at')
        .gte('entry_date', iso(rangeStart)).lte('entry_date', iso(rangeEnd))
        .order('entry_date').order('id');
      if (!mounted) return;
      setState(() { entries = List<Map<String, dynamic>>.from(rows); loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { loading = false; error = '$e'; });
    }
  }

  Future<void> _moveRange(int direction) async {
    setState(() {
      final shift = Duration(days: selectedRangeLength.inDays * direction);
      rangeStart = rangeStart.add(shift);
      rangeEnd = rangeEnd.add(shift);
    });
    await _loadWeek();
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: rangeStart, end: rangeEnd),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'စတင်ရက်နှင့် ဆုံးရက် ရွေးချယ်ပါ',
      cancelText: 'မလုပ်တော့ပါ',
      confirmText: 'အသုံးပြုမည်',
      saveText: 'အသုံးပြုမည်',
    );
    if (picked == null) return;
    setState(() {
      rangeStart = _day(picked.start);
      rangeEnd = _day(picked.end);
    });
    await _loadWeek();
  }

  Future<void> _settings() async {
    final c = TextEditingController(text: money(rate));
    final key = GlobalKey<FormState>();
    final value = await showDialog<double>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('တစ်ကြောင်းနှုန်း ပြင်ဆင်ရန်'),
      content: Form(key: key, child: TextFormField(
        controller: c, autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(labelText: 'တစ်ကြောင်းနှုန်း (Ks)', border: OutlineInputBorder()),
        validator: (v) { final n = double.tryParse((v ?? '').trim()); return n == null || n < 0 ? 'မှန်ကန်သော ဈေးနှုန်းထည့်ပါ။' : null; },
      )),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('မလုပ်တော့ပါ')),
        FilledButton(onPressed: () { if (key.currentState!.validate()) Navigator.pop(ctx, double.parse(c.text.trim())); }, child: const Text('သိမ်းမည်')),
      ],
    ));
    c.dispose();
    if (value == null) return;
    try {
      await db.from('app_settings').upsert({'id': 1, 'rate_per_line': value, 'updated_at': DateTime.now().toUtc().toIso8601String()}, onConflict: 'id');
      if (!mounted) return;
      setState(() => rate = value);
      message('တစ်ကြောင်းနှုန်း ပြင်ဆင်ပြီးပါပြီ။');
    } catch (e) { message('သိမ်းဆည်း၍မရပါ။ $e'); }
  }

  Future<void> _add() async {
    final movie = TextEditingController(), lines = TextEditingController(), trans = TextEditingController();
    final key = GlobalKey<FormState>();
    DateTime date = DateTime.now();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) {
      final count = int.tryParse(lines.text.trim()) ?? 0;
      return AlertDialog(
        title: const Text('အသစ်ထည့်ရန်'),
        content: SizedBox(width: 420, child: SingleChildScrollView(child: Form(key: key, child: Column(mainAxisSize: MainAxisSize.min, children: [
          OutlinedButton.icon(icon: const Icon(Icons.calendar_month), label: Text('နေ့ရက် - ${iso(date)}'),
            onPressed: () async {
              final picked = await showDatePicker(context: ctx, initialDate: date, firstDate: DateTime(2000), lastDate: DateTime(2100),
                helpText: 'နေ့ရက်ရွေးချယ်ပါ', cancelText: 'မလုပ်တော့ပါ', confirmText: 'ရွေးမည်');
              if (picked != null) refresh(() => date = picked);
            }),
          const SizedBox(height: 10),
          TextFormField(controller: movie, decoration: const InputDecoration(labelText: 'ဇာတ်ကားအမည်', border: OutlineInputBorder()),
            validator: (v) => v == null || v.trim().isEmpty ? 'ဇာတ်ကားအမည် ဖြည့်ပါ။' : null),
          const SizedBox(height: 10),
          TextFormField(controller: lines, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Lines အရေအတွက်', border: OutlineInputBorder()),
            onChanged: (_) => refresh(() {}),
            validator: (v) { final n = int.tryParse((v ?? '').trim()); return n == null || n < 0 ? 'Lines အရေအတွက် မှန်ကန်စွာထည့်ပါ။' : null; }),
          const SizedBox(height: 10),
          TextFormField(controller: trans, decoration: const InputDecoration(labelText: 'Trans Name', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          Container(width: double.infinity, padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFEAF1FC), borderRadius: BorderRadius.circular(10)),
            child: Text('ကျသင့်ငွေ - ${money(count * rate)} Ks', style: const TextStyle(fontWeight: FontWeight.bold))),
        ])))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('မလုပ်တော့ပါ')),
          FilledButton(onPressed: () { if (key.currentState!.validate()) Navigator.pop(ctx, true); }, child: const Text('သိမ်းမည်')),
        ],
      );
    }));
    if (ok != true) { movie.dispose(); lines.dispose(); trans.dispose(); return; }
    try {
      final count = int.parse(lines.text.trim());
      await db.from('movie_translations').insert({
        'entry_date': iso(date), 'movie_name': movie.text.trim(), 'lines_count': count,
        'fee': count * rate, 'trans_name': trans.text.trim().isEmpty ? null : trans.text.trim(),
      });
      message('စာရင်းသိမ်းဆည်းပြီးပါပြီ။');
      await _loadWeek();
    } catch (e) { message('စာရင်းသိမ်းဆည်း၍မရပါ။ $e'); }
    finally { movie.dispose(); lines.dispose(); trans.dispose(); }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('စာရင်းဖျက်ရန်'),
      content: Text('“${item['movie_name']}” ကို ဖျက်မှာ သေချာပါသလား။'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('မဖျက်တော့ပါ')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('ဖျက်မည်')),
      ],
    ));
    if (ok != true) return;
    try {
      await db.from('movie_translations').delete().eq('id', item['id']);
      message('စာရင်းဖျက်ပြီးပါပြီ။');
      await _loadWeek();
    } catch (e) { message('ဖျက်၍မရပါ။ $e'); }
  }

  String _pad(String s, int w) => s.length >= w ? s : s + (' ' * (w - s.length));

  Future<void> _exportPng() async {
    if (exportingPng) return;
    setState(() => exportingPng = true);
    try {
      final savedLocation = await exportTranslationTablePng(
        title: 'ဇာတ်ကားဘာသာပြန် စာရင်း',
        dateRange: '${iso(rangeStart)} မှ ${iso(rangeEnd)}',
        rate: money(rate),
        rows: entries.map((e) => <String>[
          '${e['entry_date'] ?? ''}',
          '${e['movie_name'] ?? ''}',
          '${e['lines_count'] ?? 0}',
          '${money(num.tryParse('${e['fee']}') ?? 0)} Ks',
          '${e['trans_name'] ?? ''}',
        ]).toList(),
        total: '${money(weeklyTotal)} Ks',
      );
      if (!mounted) return;
      message(savedLocation);
    } catch (e) {
      message('PNG ပုံထုတ်၍မရပါ။ $e');
    } finally {
      if (mounted) setState(() => exportingPng = false);
    }
  }

  Future<void> _export() async {
    if (exporting) return;
    setState(() => exporting = true);
    try {
      final out = StringBuffer()
        ..writeln('ဇာတ်ကားဘာသာပြန် စာရင်း (ရွေးချယ်ထားသောကာလ)')
        ..writeln('ရက်စွဲ: ${iso(rangeStart)} ~ ${iso(rangeEnd)}')
        ..writeln('တစ်ကြောင်းနှုန်း: ${money(rate)} Ks')
        ..writeln()
        ..writeln('နေ့ရက် | ဇာတ်ကားအမည် | Lines | ကျသင့်ငွေ | Trans Name')
        ..writeln('-' * 90);
      for (final e in entries) {
        final date = '${e['entry_date'] ?? ''}', title = '${e['movie_name'] ?? ''}';
        final count = '${e['lines_count'] ?? 0}', fee = money(num.tryParse('${e['fee']}') ?? 0);
        final trans = '${e['trans_name'] ?? ''}';
        out.writeln('${_pad(date, 12)} | ${_pad(title, 24)} | ${_pad(count, 7)} | ${_pad('$fee Ks', 14)} | $trans');
      }
      out..writeln('-' * 90)..writeln('ရွေးချယ်ထားသောကာလ စုစုပေါင်း ကျသင့်ငွေ: ${money(weeklyTotal)} Ks');
      final name = 'translation_${iso(rangeStart)}_to_${iso(rangeEnd)}.txt';
      final savedLocation = await saveAndShareTextFile(name, out.toString());
      if (!mounted) return;
      message(savedLocation);
    } catch (e) { message('ဖိုင်ထုတ်၍မရပါ။ $e'); }
    finally { if (mounted) setState(() => exporting = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ဇာတ်ကားဘာသာပြန် စာရင်း', style: TextStyle(fontWeight: FontWeight.bold)),
      actions: [
        IconButton(tooltip: 'နှုန်းထားပြင်ဆင်ရန်', onPressed: _settings, icon: const Icon(Icons.settings_outlined)),
        IconButton(tooltip: 'ဇယားကို PNG ပုံထုတ်ရန်', onPressed: exportingPng ? null : _exportPng,
          icon: exportingPng ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.image_outlined)),
        IconButton(tooltip: 'ရွေးထားသောကာလ ဖိုင်ထုတ်ရန်', onPressed: exporting ? null : _export,
          icon: exporting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download_outlined)),
      ]),
    floatingActionButton: FloatingActionButton.extended(onPressed: _add, icon: const Icon(Icons.add), label: const Text('အသစ်ထည့်ရန်')),
    body: RefreshIndicator(onRefresh: _loadWeek, child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), children: [
      _dateRangeSelector(), const SizedBox(height: 14), _summary(), const SizedBox(height: 18),
      Row(children: [const Text('ဘာသာပြန်စာရင်း', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const Spacer(), Text('${entries.length} ခု', style: const TextStyle(color: Colors.grey))]),
      const SizedBox(height: 10),
      if (loading) const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
      else if (error != null) _empty(Icons.cloud_off_outlined, 'ဒေတာရယူ၍မရပါ', error!, action: TextButton.icon(onPressed: _loadWeek, icon: const Icon(Icons.refresh), label: const Text('ပြန်ကြိုးစားမည်')))
      else if (entries.isEmpty) _empty(Icons.receipt_long_outlined, 'ဒီရက်အပိုင်းအခြားအတွက် စာရင်းမရှိသေးပါ', 'အသစ်ထည့်ရန် ခလုတ်ကိုနှိပ်ပါ။')
      else ...entries.map(_entryCard),
    ])),
  );

  Widget _dateRangeSelector() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
    child: Row(children: [
      IconButton(tooltip: 'ယခင်ကာလ', onPressed: () => _moveRange(-1), icon: const Icon(Icons.chevron_left)),
      Expanded(child: Column(children: [
        const Text('စတင်ရက်မှ ဆုံးရက်အထိ ရွေးချယ်ပါ', style: TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 3),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: _pickDateRange,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
              Text('${iso(rangeStart)}  မှ  ${iso(rangeEnd)}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 6),
              const Icon(Icons.calendar_month, size: 17),
            ]),
          ),
        ),
      ])),
      IconButton(tooltip: 'နောက်ကာလ', onPressed: () => _moveRange(1), icon: const Icon(Icons.chevron_right)),
    ]),
  );

  Widget _summary() => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF345D9D), Color(0xFF648BC5)]), borderRadius: BorderRadius.circular(18)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('တစ်ကြောင်းနှုန်း', style: TextStyle(color: Colors.white70, fontSize: 13)),
      const SizedBox(height: 4),
      Text('1 Line = ${money(rate)} Ks', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
      const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider(color: Colors.white30, height: 1)),
      const Text('ရွေးချယ်ထားသောကာလ စုစုပေါင်း ကျသင့်ငွေ', style: TextStyle(color: Colors.white70, fontSize: 13)),
      const SizedBox(height: 4),
      Text('${money(weeklyTotal)} Ks', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
    ]),
  );

  Widget _entryCard(Map<String, dynamic> e) {
    final fee = num.tryParse('${e['fee']}') ?? 0;
    return Card(elevation: 0, color: Colors.white, margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(padding: const EdgeInsets.fromLTRB(14, 12, 6, 12), child: Row(children: [
        Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFFEAF1FC), borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.movie_outlined, color: Color(0xFF345D9D))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${e['movie_name']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 4),
          Text('${e['entry_date']}  •  ${e['trans_name'] ?? 'အမည်မဖော်ပြထားပါ'}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          const SizedBox(height: 4),
          Text('${money(fee)} Ks', style: const TextStyle(color: Color(0xFF345D9D), fontWeight: FontWeight.bold)),
        ])),
        IconButton(tooltip: 'ဖျက်ရန်', onPressed: () => _delete(e), icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
      ])),
    );
  }

  Widget _empty(IconData icon, String title, String subtitle, {Widget? action}) => Container(
    padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
    child: Column(children: [
      Icon(icon, size: 42, color: Colors.blueGrey.shade300), const SizedBox(height: 10),
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 5),
      Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
      if (action != null) action,
    ]),
  );
}
