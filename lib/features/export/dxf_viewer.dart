part of '../../main.dart';

class _G {
  final int c;
  final String v;
  _G(this.c, this.v);
}

class _E {
  final String t;
  final List<_G> g = [];
  _E(this.t);
  double n(int c, [double d = 0]) {
    for (final x in g) { if (x.c == c) return double.tryParse(x.v) ?? d; }
    return d;
  }
  String s(int c) {
    for (final x in g) { if (x.c == c) return x.v; }
    return '';
  }
  List<double> all(int c) => [for (final x in g) if (x.c == c) double.tryParse(x.v) ?? 0];
}

class _Dxf {
  final List<_E> ents = [];
  final Map<String, List<_E>> blocks = {};
  final Map<String, List<double>> base = {};
}

_Dxf parseDxf(String text) {
  final lines = text.split(RegExp(r'\r?\n'));
  final out = _Dxf();
  var sec = '';
  _E? e;
  _E? hdr;
  String? blk;
  for (var i = 0; i + 1 < lines.length; i += 2) {
    final c = int.tryParse(lines[i].trim());
    if (c == null) { i--; continue; }
    final v = lines[i + 1].trim();
    if (c == 0) {
      if (hdr != null && blk == null) {
        blk = hdr.s(2);
        out.blocks[blk] = [];
        out.base[blk] = [hdr.n(10), hdr.n(20)];
        hdr = null;
      }
      if (v == 'SECTION') { sec = ''; e = null; continue; }
      if (v == 'ENDSEC') { sec = ''; e = null; blk = null; continue; }
      if (v == 'EOF') break;
      if (v == 'ENDBLK') { blk = null; e = null; continue; }
      if (v == 'BLOCK') { hdr = _E('BLOCK'); e = hdr; blk = null; continue; }
      e = _E(v);
      if (sec == 'BLOCKS' && blk != null) {
        out.blocks[blk]!.add(e);
      } else if (sec == 'ENTITIES') {
        out.ents.add(e);
      }
    } else if (c == 2 && sec.isEmpty && e == null) {
      sec = v;
    } else {
      e?.g.add(_G(c, v));
    }
  }
  return out;
}

List<double> _mul(List<double> p, List<double> q) => [
      p[0] * q[0] + p[2] * q[1],
      p[1] * q[0] + p[3] * q[1],
      p[0] * q[2] + p[2] * q[3],
      p[1] * q[2] + p[3] * q[3],
      p[0] * q[4] + p[2] * q[5] + p[4],
      p[1] * q[4] + p[3] * q[5] + p[5],
    ];

List<double> _arc(double cx, double cy, double r, double a1, double a2) {
  if (a2 <= a1) a2 += 360;
  final n = math.max(8, ((a2 - a1) / 10).ceil());
  final o = <double>[];
  for (var i = 0; i <= n; i++) {
    final a = (a1 + (a2 - a1) * i / n) * math.pi / 180;
    o..add(cx + r * math.cos(a))..add(cy + r * math.sin(a));
  }
  return o;
}

void _flat(List<_E> ents, _Dxf d, List<double> m, int depth, List<List<double>> out) {
  void add(List<double> pts) {
    final o = <double>[];
    for (var i = 0; i + 1 < pts.length; i += 2) {
      o..add(m[0] * pts[i] + m[2] * pts[i + 1] + m[4])..add(m[1] * pts[i] + m[3] * pts[i + 1] + m[5]);
    }
    if (o.length >= 4) out.add(o);
  }
  for (var i = 0; i < ents.length; i++) {
    final e = ents[i];
    switch (e.t) {
      case 'LINE':
        add([e.n(10), e.n(20), e.n(11), e.n(21)]);
        break;
      case 'LWPOLYLINE':
        {
          final xs = e.all(10), ys = e.all(20);
          final lp = <double>[];
          for (var k = 0; k < xs.length && k < ys.length; k++) { lp..add(xs[k])..add(ys[k]); }
          if ((e.n(70).toInt() & 1) == 1 && lp.length >= 4) { lp..add(lp[0])..add(lp[1]); }
          add(lp);
        }
        break;
      case 'POLYLINE':
        {
          final pp = <double>[];
          var j = i + 1;
          while (j < ents.length && ents[j].t == 'VERTEX') { pp..add(ents[j].n(10))..add(ents[j].n(20)); j++; }
          if ((e.n(70).toInt() & 1) == 1 && pp.length >= 4) { pp..add(pp[0])..add(pp[1]); }
          add(pp);
          i = j - 1;
        }
        break;
      case 'CIRCLE':
        add(_arc(e.n(10), e.n(20), e.n(40), 0, 360));
        break;
      case 'ARC':
        add(_arc(e.n(10), e.n(20), e.n(40), e.n(50), e.n(51)));
        break;
      case 'INSERT':
        {
          final name = e.s(2);
          final b = d.blocks[name];
          if (b != null && depth <= 4) {
            final sx = e.n(41, 1), sy = e.n(42, 1);
            final rot = e.n(50) * math.pi / 180;
            final bp = d.base[name] ?? [0.0, 0.0];
            final cs = math.cos(rot), sn = math.sin(rot);
            final a = cs * sx, bb = sn * sx, cc = -sn * sy, dd = cs * sy;
            final local = <double>[a, bb, cc, dd, e.n(10) - (a * bp[0] + cc * bp[1]), e.n(20) - (bb * bp[0] + dd * bp[1])];
            _flat(b, d, _mul(m, local), depth + 1, out);
          }
        }
        break;
      default:
        break;
    }
  }
}

class _DxfP extends CustomPainter {
  final Path path = Path();
  late final Rect box;
  _DxfP(List<List<double>> polys) {
    var x0 = double.infinity, y0 = double.infinity, x1 = -double.infinity, y1 = -double.infinity;
    for (final p in polys) {
      path.moveTo(p[0], p[1]);
      for (var i = 0; i + 1 < p.length; i += 2) {
        final x = p[i], y = p[i + 1];
        if (i > 0) path.lineTo(x, y);
        x0 = math.min(x0, x); y0 = math.min(y0, y); x1 = math.max(x1, x); y1 = math.max(y1, y);
      }
    }
    box = Rect.fromLTRB(x0, y0, x1, y1);
  }
  @override
  void paint(Canvas c, Size s) {
    final w = box.width, h = box.height;
    if (w <= 0 || h <= 0) return;
    final k = math.min(s.width / w, s.height / h) * 0.95;
    c.save();
    c.translate((s.width - w * k) / 2, (s.height + h * k) / 2);
    c.scale(k, -k);
    c.translate(-box.left, -box.top);
    c.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 1 / k..color = Colors.black);
    c.restore();
  }
  @override
  bool shouldRepaint(_DxfP o) => false;
}

class DxfViewScreen extends StatefulWidget {
  final String path, name;
  const DxfViewScreen(this.path, this.name, {super.key});
  @override
  State<DxfViewScreen> createState() => _DxfVS();
}

class _DxfVS extends State<DxfViewScreen> {
  _DxfP? painter;
  String? err;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final bytes = await File(widget.path).readAsBytes();
      if (bytes.length > 22 && String.fromCharCodes(bytes.sublist(0, 18)) == 'AutoCAD Binary DXF') throw 'ملف DXF ثنائي (Binary). احفظه ASCII DXF أو PDF.';
      final d = parseDxf(utf8.decode(bytes, allowMalformed: true));
      final out = <List<double>>[];
      _flat(d.ents, d, [1, 0, 0, 1, 0, 0], 0, out);
      if (out.isEmpty) throw 'ما لقيتش عناصر رسم قابلة للعرض.';
      if (mounted) setState(() => painter = _DxfP(out));
    } catch (e) {
      if (mounted) setState(() => err = '$e');
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(widget.name, overflow: TextOverflow.ellipsis), actions: [IconButton(icon: const Icon(Icons.share), onPressed: () => Share.shareXFiles([XFile(widget.path)]))]),
        body: err != null
            ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text('تعذّر عرض الرسم\n$err', textAlign: TextAlign.center)))
            : painter == null
                ? const Center(child: CircularProgressIndicator())
                : LayoutBuilder(
                    builder: (ctx, cons) => InteractiveViewer(
                      maxScale: 60,
                      child: Container(color: Colors.white, width: cons.maxWidth, height: cons.maxHeight, child: CustomPaint(painter: painter)),
                    ),
                  ),
      );
}
