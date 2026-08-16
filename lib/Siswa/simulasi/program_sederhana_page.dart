import 'dart:math' as math;
import 'package:flutter/material.dart';

/// ============================================================================
/// MODEL SOAL
/// ============================================================================

class SoalPS {
  final int nomor;
  final String kategori; // badge kecil, mis. "Program Sederhana"
  final String emoji;
  final String judul;
  final String deskripsi;
  final String starterCode;
  final List<String> expectedOutput; // baris-baris output yang diharapkan
  final String hint;
  final String
  kunciJawaban; // solusi referensi, ditampilkan lewat tombol "Lihat Solusi"

  const SoalPS({
    required this.nomor,
    required this.kategori,
    required this.emoji,
    required this.judul,
    required this.deskripsi,
    required this.starterCode,
    required this.expectedOutput,
    required this.hint,
    required this.kunciJawaban,
  });
}

final List<SoalPS> daftarSoalPS = [
  SoalPS(
    nomor: 1,
    kategori: 'Program Sederhana',
    emoji: '🧑‍💼',
    judul: 'Membuat Biodata Sederhana',
    deskripsi:
        "Buat variabel nama = 'Rani', umur = 22, dan kota = 'Bandung'. "
        "Tampilkan kalimat persis:\n"
        "Nama saya Rani, umur saya 22 tahun, saya tinggal di Bandung.\n"
        "menggunakan f-string.",
    starterCode:
        "# nama = 'Rani'\n# umur = 22\n# kota = 'Bandung'\n# print(f\"...\")\n",
    expectedOutput: const [
      'Nama saya Rani, umur saya 22 tahun, saya tinggal di Bandung.',
    ],
    hint:
        'Gabungkan 3 variabel dalam satu f-string, contoh: '
        'f"Nama saya {nama}, umur saya {umur} tahun, saya tinggal di {kota}."',
    kunciJawaban:
        'nama = "Rani"\numur = 22\nkota = "Bandung"\n'
        'print(f"Nama saya {nama}, umur saya {umur} tahun, saya tinggal di {kota}.")',
  ),
  SoalPS(
    nomor: 2,
    kategori: 'Program Sederhana',
    emoji: '🧮',
    judul: 'Kalkulator Sederhana',
    deskripsi:
        "Buat variabel a = 8 dan b = 4. Tampilkan berurutan 4 baris berikut "
        "menggunakan f-string:\n"
        "Hasil penjumlahan: 12\n"
        "Hasil pengurangan: 4\n"
        "Hasil perkalian: 32\n"
        "Hasil pembagian: 2.0",
    starterCode: "# a = 8\n# b = 4\n",
    expectedOutput: const [
      'Hasil penjumlahan: 12',
      'Hasil pengurangan: 4',
      'Hasil perkalian: 32',
      'Hasil pembagian: 2.0',
    ],
    hint:
        'Gunakan f"Hasil penjumlahan: {a + b}" lalu ulangi polanya untuk '
        '-, *, dan /. Ingat, hasil pembagian (/) selalu tampil sebagai desimal.',
    kunciJawaban:
        'a = 8\nb = 4\n'
        'print(f"Hasil penjumlahan: {a + b}")\n'
        'print(f"Hasil pengurangan: {a - b}")\n'
        'print(f"Hasil perkalian: {a * b}")\n'
        'print(f"Hasil pembagian: {a / b}")',
  ),
];

/// ============================================================================
/// MINI PYTHON INTERPRETER (SUBSET)
/// Mendukung: assignment, print(), f-string, int/float/str/bool, operator
/// aritmatika (+ - * / // % **), perbandingan, logika (and/or/not),
/// fungsi type()/int()/float()/str()/bool()/len().
/// TIDAK mendukung: if/else, for/while, def, list, dict, import, dll.
/// ============================================================================

class PyRuntimeErrorPS implements Exception {
  final String message;
  PyRuntimeErrorPS(this.message);
  @override
  String toString() => message;
}

class PyClassRefPS {
  final String name;
  PyClassRefPS(this.name);
}

String pyStrPS(dynamic v) {
  if (v == null) return 'None';
  if (v is bool) return v ? 'True' : 'False';
  if (v is PyClassRefPS) return "<class '${v.name}'>";
  if (v is double) return _fmtDoublePS(v);
  return v.toString();
}

String _fmtDoublePS(double d) {
  if (d.isNaN || d.isInfinite) return d.toString();
  if (d == d.roundToDouble() && d.abs() < 1e15) {
    return d.toStringAsFixed(1);
  }
  return d.toString();
}

String pyTypeNamePS(dynamic v) {
  if (v is bool) return 'bool';
  if (v is int) return 'int';
  if (v is double) return 'float';
  if (v is String) return 'str';
  if (v == null) return 'NoneType';
  return 'object';
}

class _TokPS {
  final String
  type; // num, str, fstr, ident, kw, op, lparen, rparen, comma, eof
  final dynamic value;
  _TokPS(this.type, this.value);
}

List<_TokPS> _tokenizePS(String s) {
  final toks = <_TokPS>[];
  int i = 0;
  const kwList = ['and', 'or', 'not', 'True', 'False', 'None'];
  const multiOps = ['**', '//', '==', '!=', '<=', '>='];
  while (i < s.length) {
    final c = s[i];
    if (c == ' ' || c == '\t') {
      i++;
      continue;
    }
    if (c == '(') {
      toks.add(_TokPS('lparen', '('));
      i++;
      continue;
    }
    if (c == ')') {
      toks.add(_TokPS('rparen', ')'));
      i++;
      continue;
    }
    if (c == ',') {
      toks.add(_TokPS('comma', ','));
      i++;
      continue;
    }
    // f-string: f"..." atau f'...'
    if ((c == 'f' || c == 'F') &&
        i + 1 < s.length &&
        (s[i + 1] == '"' || s[i + 1] == "'")) {
      final quote = s[i + 1];
      int j = i + 2;
      final buf = StringBuffer();
      while (j < s.length && s[j] != quote) {
        buf.write(s[j]);
        j++;
      }
      toks.add(_TokPS('fstr', buf.toString()));
      i = j + 1;
      continue;
    }
    if (c == '"' || c == "'") {
      final quote = c;
      int j = i + 1;
      final buf = StringBuffer();
      while (j < s.length && s[j] != quote) {
        if (s[j] == '\\' && j + 1 < s.length) {
          buf.write(s[j + 1]);
          j += 2;
          continue;
        }
        buf.write(s[j]);
        j++;
      }
      toks.add(_TokPS('str', buf.toString()));
      i = j + 1;
      continue;
    }
    if (RegExp(r'[0-9]').hasMatch(c)) {
      int j = i;
      bool isFloat = false;
      while (j < s.length &&
          (RegExp(r'[0-9]').hasMatch(s[j]) || (s[j] == '.' && !isFloat))) {
        if (s[j] == '.') isFloat = true;
        j++;
      }
      final numStr = s.substring(i, j);
      toks.add(
        _TokPS('num', isFloat ? double.parse(numStr) : int.parse(numStr)),
      );
      i = j;
      continue;
    }
    if (RegExp(r'[A-Za-z_]').hasMatch(c)) {
      int j = i;
      while (j < s.length && RegExp(r'[A-Za-z0-9_]').hasMatch(s[j])) {
        j++;
      }
      final word = s.substring(i, j);
      toks.add(_TokPS(kwList.contains(word) ? 'kw' : 'ident', word));
      i = j;
      continue;
    }
    String? matched;
    for (final op in multiOps) {
      if (s.startsWith(op, i)) {
        matched = op;
        break;
      }
    }
    if (matched != null) {
      toks.add(_TokPS('op', matched));
      i += matched.length;
      continue;
    }
    if ('+-*/%<>'.contains(c)) {
      toks.add(_TokPS('op', c));
      i++;
      continue;
    }
    // karakter tidak dikenal -> lewati
    i++;
  }
  toks.add(_TokPS('eof', null));
  return toks;
}

class PythonSimulatorPS {
  final Map<String, dynamic> env = {};
  final List<String> output = [];
  String? error;

  bool run(String code) {
    env.clear();
    output.clear();
    error = null;
    final lines = code.split('\n');
    try {
      for (final raw in lines) {
        final line = _stripComment(raw).trim();
        if (line.isEmpty) continue;
        _execLine(line);
      }
      return true;
    } catch (e) {
      error = e is PyRuntimeErrorPS ? e.message : 'Terjadi kesalahan: $e';
      return false;
    }
  }

  String _stripComment(String line) {
    bool inSingle = false, inDouble = false;
    for (int i = 0; i < line.length; i++) {
      final c = line[i];
      if (c == "'" && !inDouble) inSingle = !inSingle;
      if (c == '"' && !inSingle) inDouble = !inDouble;
      if (c == '#' && !inSingle && !inDouble) {
        return line.substring(0, i);
      }
    }
    return line;
  }

  int _findAssignEq(String s) {
    bool inS = false, inD = false;
    for (int i = 0; i < s.length; i++) {
      final c = s[i];
      if (c == "'" && !inD) inS = !inS;
      if (c == '"' && !inS) inD = !inD;
      if (inS || inD) continue;
      if (c == '=') {
        final prev = i > 0 ? s[i - 1] : '';
        final next = i + 1 < s.length ? s[i + 1] : '';
        if (next == '=') continue; // ==
        if (prev == '=' || prev == '!' || prev == '<' || prev == '>') {
          continue;
        }
        return i;
      }
    }
    return -1;
  }

  void _execLine(String line) {
    final eqIdx = _findAssignEq(line);
    if (eqIdx != -1) {
      final name = line.substring(0, eqIdx).trim();
      final exprStr = line.substring(eqIdx + 1).trim();
      if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) {
        throw PyRuntimeErrorPS('Nama variabel tidak valid: "$name"');
      }
      final v = _ExprParserPS(_tokenizePS(exprStr), env, this).parse();
      env[name] = v;
      return;
    }
    // baris tanpa '=' -> dievaluasi sebagai ekspresi (biasanya print(...))
    _ExprParserPS(_tokenizePS(line), env, this).parse();
  }
}

class _ExprParserPS {
  final List<_TokPS> toks;
  final Map<String, dynamic> env;
  final PythonSimulatorPS? sim;
  int pos = 0;
  _ExprParserPS(this.toks, this.env, [this.sim]);

  _TokPS get _cur => toks[pos];

  dynamic parse() => _orExpr();

  bool _truthy(dynamic v) {
    if (v == null) return false;
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) return v.isNotEmpty;
    return true;
  }

  dynamic _orExpr() {
    var left = _andExpr();
    while (_cur.type == 'kw' && _cur.value == 'or') {
      pos++;
      final right = _andExpr();
      left = _truthy(left) ? left : right;
    }
    return left;
  }

  dynamic _andExpr() {
    var left = _notExpr();
    while (_cur.type == 'kw' && _cur.value == 'and') {
      pos++;
      final right = _notExpr();
      left = _truthy(left) ? right : left;
    }
    return left;
  }

  dynamic _notExpr() {
    if (_cur.type == 'kw' && _cur.value == 'not') {
      pos++;
      return !_truthy(_notExpr());
    }
    return _comparison();
  }

  dynamic _comparison() {
    final left = _arith();
    if (_cur.type == 'op' &&
        ['==', '!=', '<', '<=', '>', '>='].contains(_cur.value)) {
      final op = _cur.value as String;
      pos++;
      final right = _arith();
      switch (op) {
        case '==':
          return _eq(left, right);
        case '!=':
          return !_eq(left, right);
        case '<':
          return _cmp(left, right) < 0;
        case '<=':
          return _cmp(left, right) <= 0;
        case '>':
          return _cmp(left, right) > 0;
        case '>=':
          return _cmp(left, right) >= 0;
      }
    }
    return left;
  }

  bool _eq(dynamic a, dynamic b) {
    if (a is num && b is num) return a == b;
    return a == b;
  }

  int _cmp(dynamic a, dynamic b) {
    if (a is num && b is num) return a.compareTo(b);
    if (a is String && b is String) return a.compareTo(b);
    throw PyRuntimeErrorPS('TypeError: tidak bisa membandingkan tipe data ini');
  }

  dynamic _arith() {
    var left = _term();
    while (_cur.type == 'op' && (_cur.value == '+' || _cur.value == '-')) {
      final op = _cur.value;
      pos++;
      final right = _term();
      left = op == '+'
          ? _add(left, right)
          : _numOp(left, right, (a, b) => a - b);
    }
    return left;
  }

  dynamic _term() {
    var left = _power();
    while (_cur.type == 'op' && ['*', '/', '//', '%'].contains(_cur.value)) {
      final op = _cur.value;
      pos++;
      final right = _power();
      if (op == '*') {
        left = _numOp(left, right, (a, b) => a * b);
      } else if (op == '/') {
        left = _toD(left) / _toD(right);
      } else if (op == '//') {
        left = _floordiv(left, right);
      } else if (op == '%') {
        left = _mod(left, right);
      }
    }
    return left;
  }

  dynamic _power() {
    final left = _unary();
    if (_cur.type == 'op' && _cur.value == '**') {
      pos++;
      final right = _power();
      final result = math.pow(_toD(left), _toD(right));
      if (left is int && right is int && right >= 0) return result.toInt();
      return result.toDouble();
    }
    return left;
  }

  dynamic _unary() {
    if (_cur.type == 'op' && _cur.value == '-') {
      pos++;
      final v = _unary();
      return v is int ? -v : -_toD(v);
    }
    if (_cur.type == 'op' && _cur.value == '+') {
      pos++;
      return _unary();
    }
    return _atom();
  }

  dynamic _atom() {
    final t = _cur;
    if (t.type == 'num') {
      pos++;
      return t.value;
    }
    if (t.type == 'str') {
      pos++;
      return t.value;
    }
    if (t.type == 'fstr') {
      pos++;
      return _evalFString(t.value as String);
    }
    if (t.type == 'kw' && t.value == 'True') {
      pos++;
      return true;
    }
    if (t.type == 'kw' && t.value == 'False') {
      pos++;
      return false;
    }
    if (t.type == 'kw' && t.value == 'None') {
      pos++;
      return null;
    }
    if (t.type == 'lparen') {
      pos++;
      final v = _orExpr();
      if (_cur.type == 'rparen') pos++;
      return v;
    }
    if (t.type == 'ident') {
      final name = t.value as String;
      pos++;
      if (_cur.type == 'lparen') {
        pos++;
        final args = <dynamic>[];
        if (_cur.type != 'rparen') {
          args.add(_orExpr());
          while (_cur.type == 'comma') {
            pos++;
            args.add(_orExpr());
          }
        }
        if (_cur.type == 'rparen') pos++;
        return _callFunc(name, args);
      }
      if (!env.containsKey(name)) {
        throw PyRuntimeErrorPS(
          "NameError: nama '$name' tidak ditemukan. "
          "Pastikan variabel sudah dibuat sebelum dipakai.",
        );
      }
      return env[name];
    }
    throw PyRuntimeErrorPS('SyntaxError: ekspresi tidak valid');
  }

  dynamic _callFunc(String name, List<dynamic> args) {
    switch (name) {
      case 'print':
        final parts = args.map((a) => pyStrPS(a)).toList();
        sim?.output.add(parts.join(' '));
        return null;
      case 'type':
        if (args.isEmpty) throw PyRuntimeErrorPS('type() butuh 1 argumen');
        return PyClassRefPS(pyTypeNamePS(args[0]));
      case 'int':
        return _toInt(args[0]);
      case 'float':
        return _toD(args[0]);
      case 'str':
        return pyStrPS(args[0]);
      case 'bool':
        return _truthy(args[0]);
      case 'len':
        if (args[0] is String) return (args[0] as String).length;
        throw PyRuntimeErrorPS(
          'len() hanya didukung untuk teks di simulasi ini',
        );
      default:
        throw PyRuntimeErrorPS(
          "NameError: fungsi '$name' tidak dikenal di simulasi ini",
        );
    }
  }

  dynamic _add(dynamic a, dynamic b) {
    if (a is String && b is String) return a + b;
    if (a is num && b is num) return _numOp(a, b, (x, y) => x + y);
    throw PyRuntimeErrorPS(
      'TypeError: tidak bisa menjumlahkan tipe data berbeda',
    );
  }

  dynamic _numOp(dynamic a, dynamic b, num Function(num, num) f) {
    if (a is! num || b is! num) {
      throw PyRuntimeErrorPS('TypeError: operator ini butuh angka (int/float)');
    }
    final r = f(a, b);
    if (a is int && b is int) return r.toInt();
    return r.toDouble();
  }

  double _toD(dynamic v) {
    if (v is int) return v.toDouble();
    if (v is double) return v;
    if (v is bool) return v ? 1.0 : 0.0;
    if (v is String) return double.parse(v);
    throw PyRuntimeErrorPS('TypeError: tidak bisa dikonversi ke angka');
  }

  int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is double) return v.toInt();
    if (v is bool) return v ? 1 : 0;
    if (v is String) return int.parse(v);
    throw PyRuntimeErrorPS('TypeError: tidak bisa dikonversi ke int');
  }

  dynamic _floordiv(dynamic a, dynamic b) {
    final r = (_toD(a) / _toD(b)).floor();
    if (a is int && b is int) return r;
    return r.toDouble();
  }

  dynamic _mod(dynamic a, dynamic b) {
    final da = _toD(a), db = _toD(b);
    final r = da - (da / db).floor() * db;
    if (a is int && b is int) return r.round();
    return r;
  }

  dynamic _evalFString(String raw) {
    final buf = StringBuffer();
    int i = 0;
    while (i < raw.length) {
      if (raw[i] == '{') {
        int depth = 1;
        int j = i + 1;
        while (j < raw.length && depth > 0) {
          if (raw[j] == '{') depth++;
          if (raw[j] == '}') {
            depth--;
            if (depth == 0) break;
          }
          j++;
        }
        final inner = raw.substring(i + 1, j);
        final v = _ExprParserPS(_tokenizePS(inner), env, sim).parse();
        buf.write(pyStrPS(v));
        i = j + 1;
      } else {
        buf.write(raw[i]);
        i++;
      }
    }
    return buf.toString();
  }
}

/// ============================================================================
/// UI
/// ============================================================================

class ProgramSederhanaPage extends StatefulWidget {
  const ProgramSederhanaPage({super.key});

  @override
  State<ProgramSederhanaPage> createState() => _ProgramSederhanaPageState();
}

class _ProgramSederhanaPageState extends State<ProgramSederhanaPage> {
  int _index = 0;
  int _bintang = 0;
  int _hintTersisa = 3;

  late TextEditingController _codeController;
  List<String> _outputLines = [];
  String? _errorText;
  bool? _benar; // null = belum submit, true/false = hasil submit terakhir

  SoalPS get _soal => daftarSoalPS[_index];

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: _soal.starterCode);
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _muatSoal(int i) {
    setState(() {
      _index = i;
      _codeController.text = daftarSoalPS[i].starterCode;
      _outputLines = [];
      _errorText = null;
      _benar = null;
    });
  }

  void _jalankanKode() {
    final sim = PythonSimulatorPS();
    final ok = sim.run(_codeController.text);
    setState(() {
      _errorText = ok ? null : sim.error;
      _outputLines = sim.output;
      if (!ok) {
        _benar = false;
        return;
      }
      final aktual = sim.output.map((e) => e.trimRight()).toList();
      final harapan = _soal.expectedOutput.map((e) => e.trimRight()).toList();
      final sama =
          aktual.length == harapan.length &&
          List.generate(
            aktual.length,
            (i) => aktual[i] == harapan[i],
          ).every((e) => e);
      _benar = sama;
      if (sama) _bintang++;
    });

    if (_benar == true) {
      _tampilkanDialogBenar();
    }
  }

  void _tampilkanDialogBenar() {
    final isTerakhir = _index == daftarSoalPS.length - 1;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Text('🎉', style: TextStyle(fontSize: 28)),
            SizedBox(width: 8),
            Text('Jawaban Benar!'),
          ],
        ),
        content: Text(
          isTerakhir
              ? 'Kamu berhasil menyelesaikan semua soal simulasi ini. Mantap!'
              : 'Output kode kamu sudah sesuai. Lanjut ke soal berikutnya?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tetap di sini'),
          ),
          if (!isTerakhir)
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _muatSoal(_index + 1);
              },
              child: const Text('Lanjut'),
            ),
        ],
      ),
    );
  }

  void _pakaiHint() {
    if (_hintTersisa <= 0) return;
    setState(() => _hintTersisa--);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Text('💡', style: TextStyle(fontSize: 24)),
            SizedBox(width: 8),
            Text('Hint'),
          ],
        ),
        content: Text(_soal.hint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Oke, paham'),
          ),
        ],
      ),
    );
  }

  void _lihatSolusi() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Kunci Jawaban'),
        content: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E2E),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            _soal.kunciJawaban,
            style: const TextStyle(
              fontFamily: 'monospace',
              color: Colors.white,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: () {
              _codeController.text = _soal.kunciJawaban;
              Navigator.pop(ctx);
            },
            child: const Text('Salin ke Editor'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = daftarSoalPS.length;
    return Scaffold(
      backgroundColor: const Color(0xFFEFF3FB),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(total),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSoalCard(),
                    const SizedBox(height: 16),
                    _buildEditor(),
                    const SizedBox(height: 12),
                    _buildOutputPanel(),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _lihatSolusi,
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: const Text('Lihat Solusi'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(int total) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF162B6B), Color(0xFF2149C4)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                tooltip: 'Kembali',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  shape: const CircleBorder(),
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.code, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Simulasi Program Sederhana',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      '$_bintang',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _index > 0
                          ? () => _muatSoal(_index - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left, color: Colors.white),
                    ),
                    Expanded(
                      child: Text(
                        'Soal ${_index + 1} dari $total',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _index < total - 1
                          ? () => _muatSoal(_index + 1)
                          : null,
                      icon: const Icon(
                        Icons.chevron_right,
                        color: Colors.white,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Text(
                        'PEMULA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (_index + 1) / total,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFFFC93C)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSoalCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 4, height: 20, color: const Color(0xFF2149C4)),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F5EF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'SOAL ${_soal.nomor} · ${_soal.kategori}',
                  style: const TextStyle(
                    color: Color(0xFF1D8A6C),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${_soal.emoji}  ${_soal.judul}',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Color(0xFF102A62),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _soal.deskripsi,
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF1B2A4B),
              height: 1.4,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditor() {
    final lineCount = math.max(
      5,
      '\n'.allMatches(_codeController.text).length + 1,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: const Color(0xFF14141C),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  _dot(const Color(0xFFFF6259)),
                  const SizedBox(width: 6),
                  _dot(const Color(0xFFFFBD2E)),
                  const SizedBox(width: 6),
                  _dot(const Color(0xFF28C840)),
                  const SizedBox(width: 10),
                  const Text(
                    'main.py',
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Colors.white12),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      padding: const EdgeInsets.only(right: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(
                          lineCount,
                          (i) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1.5),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: Colors.white24,
                                fontFamily: 'monospace',
                                fontSize: 14,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Container(width: 1, color: Colors.white12),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _codeController,
                        maxLines: null,
                        minLines: 5,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'monospace',
                          fontSize: 14,
                          height: 1.5,
                        ),
                        cursorColor: const Color(0xFFFFC93C),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          hintText: '# Ketik kode Python di sini...',
                          hintStyle: TextStyle(color: Colors.white24),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color c) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
  );

  Widget _buildOutputPanel() {
    final adaHasil = _outputLines.isNotEmpty || _errorText != null;
    Color statusColor = Colors.white54;
    if (_benar == true) statusColor = const Color(0xFF4ADE80);
    if (_benar == false) statusColor = const Color(0xFFFF6B6B);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        color: const Color(0xFF14141C),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.terminal, color: Colors.white38, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'OUTPUT',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Colors.white12),
            Padding(
              padding: const EdgeInsets.all(14),
              child: !adaHasil
                  ? const Text(
                      '>  ',
                      style: TextStyle(
                        color: Colors.white38,
                        fontFamily: 'monospace',
                        fontSize: 14,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_errorText != null)
                          Text(
                            _errorText!,
                            style: const TextStyle(
                              color: Color(0xFFFF6B6B),
                              fontFamily: 'monospace',
                              fontSize: 13,
                              height: 1.5,
                            ),
                          )
                        else ...[
                          for (final line in _outputLines)
                            Text(
                              line,
                              style: const TextStyle(
                                color: Colors.white,
                                fontFamily: 'monospace',
                                fontSize: 14,
                                height: 1.5,
                              ),
                            ),
                          if (_outputLines.isEmpty)
                            const Text(
                              '(tidak ada output — apakah sudah pakai print()?)',
                              style: TextStyle(
                                color: Colors.white38,
                                fontFamily: 'monospace',
                                fontSize: 13,
                              ),
                            ),
                        ],
                        if (_benar != null) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(
                                _benar! ? Icons.check_circle : Icons.cancel,
                                color: statusColor,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _benar!
                                    ? 'Output sesuai. Kerja bagus!'
                                    : 'Output belum sesuai, coba lagi.',
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _hintTersisa > 0 ? _pakaiHint : null,
            child: Container(
              width: 64,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF6E0),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFE1A1)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('💡', style: TextStyle(fontSize: 18)),
                  Text(
                    '$_hintTersisa',
                    style: const TextStyle(
                      color: Color(0xFFB8860B),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _jalankanKode,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF162B6B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.play_arrow),
                label: const Text(
                  'RUN',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
