part of '../../main.dart';

// ======================= المقايسة + المستخلصات + المستندات =======================
const _hs = TextStyle(fontWeight: FontWeight.bold, fontSize: 15, height: 1.4);
const _small = TextStyle(fontSize: 12, color: Colors.grey);

Color tagColor(String k) => k == 'استحداث' ? Colors.green : k == 'تجاوز' ? Colors.orange : k == 'إلغاء' ? Colors.red : Colors.blueGrey;

String normD(String s) => nz(s).replaceAll(RegExp(r'[^\u0600-\u06FFa-zA-Z0-9 ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

double sim(String a, String b) {
  final x = normD(a).split(' ').where((e) => e.length > 1).toSet();
  final y = normD(b).split(' ').where((e) => e.length > 1).toSet();
  if (x.isEmpty || y.isEmpty) return 0;
  return x.intersection(y).length / x.union(y).length;
}

List<Map<String, dynamic>> loadList(Proj p, String k) {
  final j = prefs.getString('${k}_${p.id}');
  return j == null ? [] : (jsonDecode(j) as List).map((e) => Map<String, dynamic>.from(e)).toList();
}

void saveList(Proj p, String k, List<Map<String, dynamic>> l) => prefs.setString('${k}_${p.id}', jsonEncode(l));

String memoKind(String raw, String def) {
  final n = nz(raw);
  if (n.contains('استحداث')) return 'استحداث';
  if (n.contains('تجاوز')) return 'تجاوز';
  if (n.contains('الغاء')) return 'إلغاء';
  return def.isEmpty ? 'استحداث' : def;
}

List<Map<String, dynamic>> tableToItems(List<List<String>> rows) {
  final m = <String, int>{};
  final out = <Map<String, dynamic>>[];
  num? pn(String s) => num.tryParse(dg(s).replaceAll(',', '').replaceAll('%', '').trim());
  String at(List<String> r, String k) {
    final i = m[k];
    return (i == null || i >= r.length) ? '' : r[i].trim();
  }
  for (final r in rows) {
    final j = r.map(nz).toList();
    final hasD = j.any((h) => h.contains('البند') || h.contains('الوصف') || h.contains('البيان'));
    final hasQ = j.any((h) => h.contains('الكميه'));
    if (hasD && hasQ) {
      m.clear();
      for (var i = 0; i < j.length; i++) {
        final h = j[i];
        void s(String k, bool ok) { if (ok && !m.containsKey(k)) m[k] = i; }
        final isNo = h == 'م' || h.contains('رقم') || h.contains('كود');
        s('no', isNo);
        s('d', !isNo && (h.contains('البند') || h.contains('الوصف') || h.contains('البيان')));
        s('u', h.contains('الوحده'));
        s('q', h.contains('الكميه'));
        s('pr', h.contains('السعر') || h.contains('الفئه'));
        s('k', h.contains('الصفه') || h.contains('نوع التعديل') || h.contains('الحاله'));
      }
      continue;
    }
    if (!m.containsKey('d') || !m.containsKey('q')) continue;
    final d = at(r, 'd');
    final q = pn(at(r, 'q'));
    if (d.isEmpty || q == null) continue;
    out.add({'no': at(r, 'no'), 'd': d, 'u': at(r, 'u'), 'q': q, 'pr': pn(at(r, 'pr')), 'k': at(r, 'k')});
  }
  return out;
}

int findRow(List<Map<String, dynamic>> rows, String no, String d, String u, {Map<String, String>? mp}) {
  if (mp != null) {
    final id = mp['${normD(d)}|${normD(u)}'];
    if (id != null) {
      final i = rows.indexWhere((r) => r['id'] == id);
      if (i >= 0) return i;
    }
  }
  if (no.trim().isNotEmpty) {
    final i = rows.indexWhere((r) => '${r['no']}'.trim() == no.trim());
    if (i >= 0) return i;
  }
  final nd = normD(d);
  var best = -1;
  var bs = 0.0;
  for (var i = 0; i < rows.length; i++) {
    final nr = normD('${rows[i]['d']}');
    var s = nr == nd ? 1.0 : sim(nr, nd);
    final ru = normD('${rows[i]['u']}');
    if (u.trim().isNotEmpty && ru.isNotEmpty && ru != normD(u)) s -= 0.15;
    if (s > bs) { bs = s; best = i; }
  }
  return bs >= 0.6 ? best : -1;
}

List<Map<String, dynamic>> mergeBoq(Proj p) {
  final rows = <Map<String, dynamic>>[];
  final seen = <String, int>{};
  Map<String, dynamic> mk(Map m, String k, num q, bool isNew) {
    final b = '${normD('${m['d']}')}|${normD('${m['u'] ?? ''}')}';
    final c = seen[b] ?? 0;
    seen[b] = c + 1;
    return {'id': c == 0 ? b : '$b#$c', 'no': '${m['no'] ?? ''}', 'd': '${m['d']}', 'u': '${m['u'] ?? ''}', 'q': q, 'orig': isNew ? 0 : q, 'pr': m['pr'], 'k': k, 'tag': k, 'new': isNew, 'un': false, 'adj': 0};
  }
  for (final b in loadList(p, 'bq')) {
    rows.add(mk(b, 'أصلي', (b['q'] as num?) ?? 0, false));
  }
  for (final m in loadList(p, 'memo')) {
    final k = '${m['k']}';
    final q = (m['q'] as num?) ?? 0;
    if (k == 'استحداث') { rows.add(mk(m, 'استحداث', q, true)); continue; }
    final i = findRow(rows, '${m['no'] ?? ''}', '${m['d']}', '${m['u'] ?? ''}');
    if (i >= 0) {
      rows[i]['adj'] = (rows[i]['adj'] as num) + (k == 'تجاوز' ? q : -q);
    } else {
      final r = mk(m, k, k == 'إلغاء' ? -q : q, true);
      r['un'] = true;
      r['tag'] = '$k (غير مرتبط بالمقايسة)';
      rows.add(r);
    }
  }
  for (final r in rows) {
    final a = r['adj'] as num;
    if (a == 0 || r['un'] == true) continue;
    num q = (r['q'] as num) + a;
    if (q < 0) q = 0;
    r['q'] = q;
    if (r['k'] == 'استحداث') { r['tag'] = a > 0 ? 'استحداث + تجاوز ${fmt(a)}' : 'استحداث - ${fmt(-a)}'; continue; }
    r['k'] = a > 0 ? 'تجاوز' : 'إلغاء';
    r['tag'] = a > 0 ? 'تجاوز +${fmt(a)}' : (q == 0 ? 'ملغي بالكامل' : 'إلغاء ${fmt(-a)}');
  }
  return rows;
}

List<Map<String, dynamic>> allExtracts(Proj p) {
  final out = <Map<String, dynamic>>[];
  for (final e in loadList(p, 'ext')) {
    out.add({'no': e['no'], 'date': e['date'], 'src': 'مستورد', 'items': e['items']});
  }
  for (var ex = 0; ex < exs.length; ex++) {
    final j = prefs.getString('boq_${p.id}_$ex');
    if (j == null) continue;
    final rows = (jsonDecode(j) as List).map((e) => Map<String, dynamic>.from(e)).toList();
    if (rows.isEmpty) continue;
    final dates = rows.map((r) => '${r['dt'] ?? ''}').where((s) => s.isNotEmpty).toList()..sort();
    out.add({
      'no': exs[ex],
      'date': dates.isEmpty ? '' : dates.last,
      'src': 'من الحصر',
      'items': totals(rows).map((t) => {'d': t[0], 'u': t[1], 'q': t[2]}).toList(),
    });
  }
  return out;
}

Map<String, dynamic> computeSpend(Proj p) {
  final rows = mergeBoq(p);
  final mp = Map<String, String>.from(jsonDecode(prefs.getString('map_${p.id}') ?? '{}'));
  final by = <String, List<Map<String, dynamic>>>{};
  final un = <Map<String, dynamic>>[];
  for (final e in allExtracts(p)) {
    for (final it in (e['items'] as List)) {
      final q = (it['q'] as num?) ?? 0;
      final i = findRow(rows, '${it['no'] ?? ''}', '${it['d']}', '${it['u'] ?? ''}', mp: mp);
      final rec = <String, dynamic>{'ex': '${e['no']}', 'date': '${e['date'] ?? ''}', 'q': q};
      if (i < 0) {
        un.add({...rec, 'd': '${it['d']}', 'u': '${it['u'] ?? ''}'});
      } else {
        (by[rows[i]['id'] as String] ??= []).add(rec);
      }
    }
  }
  return {'rows': rows, 'by': by, 'un': un};
}

Widget _statBox(String t, String v, Color col) => Column(children: [
      Text(v, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: col)),
      Text(t, style: _small),
    ]);

class SpentTab extends StatefulWidget {
  final Proj p;
  const SpentTab(this.p, {super.key});
  @override
  State<SpentTab> createState() => _SpentS();
}

class _SpentS extends State<SpentTab> {
  Map<String, dynamic> d = {};
  String f = 'الكل';

  @override
  void initState() {
    super.initState();
    d = computeSpend(widget.p);
  }

  void refresh() {
    if (mounted) setState(() => d = computeSpend(widget.p));
  }

  Future<void> importExtract() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.any);
    final path = r?.files.single.path;
    if (path == null || !mounted) return;
    final low = path.toLowerCase();
    if (low.endsWith('.pdf') || low.endsWith('.jpg') || low.endsWith('.jpeg') || low.endsWith('.png')) {
      await msg(context, 'المستخلص الممسوح (PDF أو صورة) لازم يتحول لجدول بنود الأول. ابعته للمساعد (Claude) وهو يرجعلك ملف Excel أو JSON، وبعدين استورده من هنا.');
      return;
    }
    try {
      List<Map<String, dynamic>> items;
      String no = '';
      String date = '';
      if (low.endsWith('.xlsx')) {
        items = tableToItems(await readXlsx(path));
      } else {
        final j = jsonDecode(await File(path).readAsString());
        if (j is List) {
          items = j.map((e) => Map<String, dynamic>.from(e)).toList();
        } else {
          final m = Map<String, dynamic>.from(j);
          items = (m['items'] as List).map((e) => Map<String, dynamic>.from(e)).toList();
          no = '${m['no'] ?? ''}';
          date = '${m['date'] ?? ''}';
        }
      }
      items = items.where((e) => '${e['d'] ?? ''}'.isNotEmpty && e['q'] is num).toList();
      if (items.isEmpty) throw 'empty';
      if (no.isEmpty) {
        if (!mounted) return;
        final a = await askText(context, 'رقم المستخلص (مثال: جاري 3)');
        if (a == null || a.trim().isEmpty) return;
        no = a.trim();
        if (!mounted) return;
        date = ((await askText(context, 'تاريخ المستخلص', init: today())) ?? '').trim();
      }
      final l = loadList(widget.p, 'ext')..removeWhere((e) => '${e['no']}' == no);
      l.add({'no': no, 'date': date, 'items': items});
      saveList(widget.p, 'ext', l);
      refresh();
      if (mounted) snack(context, 'تم استيراد مستخلص $no (${items.length} بند)');
    } catch (_) {
      if (mounted) await msg(context, 'تعذّر قراءة المستخلص. لازم يكون Excel فيه أعمدة (البند، الوحدة، الكمية) أو ملف JSON.');
    }
  }

  Future<void> link(Map<String, dynamic> it, List<Map<String, dynamic>> rows) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * .75,
        child: Column(children: [
          Padding(padding: const EdgeInsets.all(12), child: Text('اربط "${it['d']}" ببند من المقايسة', style: bold)),
          Expanded(
            child: ListView(children: [
              for (final r in rows) ListTile(dense: true, title: Text('${r['no']} ${r['d']}'), subtitle: Text('${r['u']}'), onTap: () => Navigator.pop(ctx, '${r['id']}')),
            ]),
          ),
        ]),
      ),
    );
    if (id == null) return;
    final mp = Map<String, String>.from(jsonDecode(prefs.getString('map_${widget.p.id}') ?? '{}'));
    mp['${normD('${it['d']}')}|${normD('${it['u']}')}'] = id;
    await prefs.setString('map_${widget.p.id}', jsonEncode(mp));
    refresh();
  }

  @override
  Widget build(BuildContext c) {
    final p = widget.p;
    final rows = (d['rows'] as List).cast<Map<String, dynamic>>();
    final by = d['by'] as Map<String, List<Map<String, dynamic>>>;
    final un = (d['un'] as List).cast<Map<String, dynamic>>();
    final exts = allExtracts(p);
    num spentQ(Map<String, dynamic> r) => (by[r['id']] ?? <Map<String, dynamic>>[]).fold<num>(0, (a, e) => a + (e['q'] as num));
    num tv = 0, sv = 0;
    var hasPr = false;
    var full = 0, part = 0, none = 0;
    for (final r in rows) {
      final q = r['q'] as num;
      final s = spentQ(r);
      final pr = r['pr'] as num?;
      if (pr != null) { hasPr = true; tv += pr * q; sv += pr * s; }
      if (q > 0 && s >= q) { full++; } else if (s > 0) { part++; } else { none++; }
    }
    bool pass(Map<String, dynamic> r) {
      final s = spentQ(r);
      final q = r['q'] as num;
      switch (f) {
        case 'تم صرفه': return s > 0;
        case 'المتبقي': return q - s > 0;
        case 'استحداث': return r['k'] == 'استحداث';
        case 'تجاوز': return r['k'] == 'تجاوز';
        case 'إلغاء': return r['k'] == 'إلغاء';
        default: return true;
      }
    }
    final ratio = hasPr ? (tv == 0 ? 0.0 : (sv / tv).clamp(0, 1).toDouble()) : (rows.isEmpty ? 0.0 : (full + part * .5) / rows.length);
    final shown = rows.where(pass).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ما تم صرفه / المتبقي', style: bold),
            const SizedBox(height: 8),
            if (rows.isEmpty)
              const Text('ارفع المقايسة من تبويب "المستندات" الأول، وبعدها استورد المستخلصات هنا.', style: TextStyle(color: Colors.grey))
            else ...[
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: hasPr
                  ? [_statBox('المقايسة (جنيه)', nf(tv.round()), Colors.blueGrey), _statBox('تم صرفه', nf(sv.round()), Colors.green), _statBox('المتبقي', nf((tv - sv).round()), Colors.orange)]
                  : [_statBox('صُرف كليًا', '$full', Colors.green), _statBox('جزئيًا', '$part', Colors.orange), _statBox('لم يُصرف', '$none', Colors.red)]),
              const SizedBox(height: 10),
              LinearProgressIndicator(value: ratio, minHeight: 10, borderRadius: BorderRadius.circular(5)),
              Text('${(ratio * 100).round()}% ${hasPr ? 'من قيمة المقايسة' : 'تقدير حسب الكميات'}', style: _small),
            ],
          ]),
        ),
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('المستخلصات (${exts.length})', style: bold),
            const Text('مستخلصات الحصر بتتضاف هنا تلقائيًا.', style: _small),
            for (final e in exts)
              ListTile(
                dense: true,
                title: Text('${e['no']}'),
                subtitle: Text('${(e['date'] ?? '').toString().isEmpty ? 'بدون تاريخ' : e['date']} • ${(e['items'] as List).length} بند • ${e['src']}'),
                trailing: e['src'] == 'مستورد'
                    ? IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          if (await confirm(c, 'حذف المستخلص ${e['no']}؟')) {
                            saveList(p, 'ext', loadList(p, 'ext')..removeWhere((x) => '${x['no']}' == '${e['no']}'));
                            refresh();
                          }
                        },
                      )
                    : null,
              ),
            const SizedBox(height: 6),
            OutlinedButton.icon(onPressed: importExtract, icon: const Icon(Icons.upload_file), label: const Text('استيراد مستخلص (Excel / JSON)')),
          ]),
        ),
      ),
      if (rows.isNotEmpty) ...[
        Wrap(spacing: 6, children: [
          for (final t in ['الكل', 'تم صرفه', 'المتبقي', 'استحداث', 'تجاوز', 'إلغاء']) ChoiceChip(label: Text(t), selected: f == t, onSelected: (_) => setState(() => f = t)),
        ]),
        const SizedBox(height: 6),
        for (final r in shown) _rowCard(r, by[r['id']] ?? <Map<String, dynamic>>[], spentQ(r)),
        if (shown.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('لا توجد بنود في هذا التصنيف.', style: TextStyle(color: Colors.grey))),
      ],
      if (un.isNotEmpty) ...[
        const Divider(),
        Text('بنود مستخلصات غير مطابقة للمقايسة (${un.length})', style: bold),
        for (final u in un)
          Card(
            child: ListTile(
              dense: true,
              title: Text('${u['d']}'),
              subtitle: Text('${u['ex']} بتاريخ ${u['date']} • ${fmt(u['q'] as num)} ${u['u']}'),
              trailing: TextButton(onPressed: () => link(u, rows), child: const Text('ربط')),
            ),
          ),
      ],
    ]);
  }

  Widget _rowCard(Map<String, dynamic> r, List<Map<String, dynamic>> list, num s) {
    final q = r['q'] as num;
    final rem = q - s;
    final pr = r['pr'] as num?;
    final title = ('${r['no']}'.isEmpty ? '' : '${r['no']} - ') + '${r['d']}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(title, style: _hs)),
            const SizedBox(width: 6),
            Chip(label: Text('${r['tag']}', style: const TextStyle(fontSize: 11, color: Colors.white)), backgroundColor: tagColor('${r['k']}'), visualDensity: VisualDensity.compact),
          ]),
          const SizedBox(height: 4),
          Wrap(spacing: 14, children: [
            Text('المقايسة: ${fmt(q)} ${r['u']}'),
            Text('تم صرفه: ${fmt(s)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
            Text('المتبقي: ${fmt(rem)}', style: TextStyle(color: rem < 0 ? Colors.red : Colors.orange, fontWeight: FontWeight.bold)),
          ]),
          if (pr != null) Text('بالجنيه  •  المقايسة ${nf((pr * q).round())}  •  تم ${nf((pr * s).round())}  •  متبقي ${nf((pr * rem).round())}', style: _small),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: q <= 0 ? 0.0 : (s / q).clamp(0, 1).toDouble(), minHeight: 6, borderRadius: BorderRadius.circular(3)),
          if (rem < 0) const Text('⚠ المنصرف أكبر من كمية المقايسة', style: TextStyle(color: Colors.red, fontSize: 12)),
          for (final e in list) Text('• ${e['ex']} بتاريخ ${(e['date'] ?? '').toString().isEmpty ? '—' : e['date']}  —  ${fmt(e['q'] as num)} ${r['u']}', style: _small),
          if (list.isEmpty) const Text('لم يُصرف في أي مستخلص بعد', style: _small),
        ]),
      ),
    );
  }
}
