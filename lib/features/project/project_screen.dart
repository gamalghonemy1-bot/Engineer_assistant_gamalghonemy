part of '../../main.dart';

class ProjScr extends StatefulWidget {
  final Proj p;
  final int initial;
  const ProjScr(this.p, {super.key, this.initial = 0});
  @override
  State<ProjScr> createState() => _ProjS();
}

class _ProjS extends State<ProjScr> {
  late int i = widget.initial;
  final spentKey = GlobalKey<_SpentS>();
  @override
  Widget build(BuildContext c) {
    final p = widget.p;
    return Scaffold(
      appBar: AppBar(title: Text(p.name, overflow: TextOverflow.ellipsis)),
      body: IndexedStack(index: i, children: [StatTab(p), BoqTab(p), FollowTab(p), SpentTab(p, key: spentKey), DocsTab(p)]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) {
          setState(() => i = v);
          if (v == 3) spentKey.currentState?.refresh();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'الموقف'),
          NavigationDestination(icon: Icon(Icons.straighten), label: 'الحصر'),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'متابعة'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'الصرف'),
          NavigationDestination(icon: Icon(Icons.folder_copy), label: 'المستندات'),
        ],
      ),
    );
  }
}

class StatTab extends StatelessWidget {
  final Proj p;
  const StatTab(this.p, {super.key});
  @override
  Widget build(BuildContext c) {
    final d = DateTime.tryParse(p.e.replaceAll('/', '-'));
    final late = d != null && d.isBefore(DateTime.now()) && (p.pc ?? 0) < 100;
    final rows = [
      ['الرقم التعريفي', p.id],
      ['النوع', '${p.type} - ${p.work}'],
      ['الموقف', p.st],
      ['المقاول', p.cn],
      ['المهندس المشرف', p.eng],
      ['تسليم الموقع', p.sd],
      ['النهو بعد المدة', p.e + (late ? ' ⚠️ متأخر' : '')],
      ['قيمة أمر الإسناد', nf(p.v)],
      ['المنصرف', nf(p.pd)],
      ['القطاع / الخطة', p.sec],
      ['ملاحظات', p.n.isEmpty ? '—' : p.n],
    ];
    return ListView(padding: const EdgeInsets.all(14), children: [
      Text('${p.pc ?? 0}%', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Theme.of(c).colorScheme.primary)),
      LinearProgressIndicator(value: (p.pc ?? 0) / 100, minHeight: 12, borderRadius: BorderRadius.circular(6)),
      const SizedBox(height: 6),
      Text('نسبة الصرف: ${p.pp == null ? '—' : '${p.pp}%'}'),
      const Divider(),
      for (final r in rows)
        ListTile(dense: true, title: Text(r[0], style: const TextStyle(color: Colors.grey, fontSize: 13)), subtitle: Text(r[1], style: const TextStyle(fontSize: 15))),
    ]);
  }
}
