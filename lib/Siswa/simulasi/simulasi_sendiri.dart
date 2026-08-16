import 'dart:math' as math;
import 'package:flutter/material.dart';

/// ============================================================================
/// MINI PYTHON INTERPRETER (SUBSET)
/// Mendukung: assignment, print(), f-string, int/float/str/bool, operator
/// aritmatika (+ - * / // % **), perbandingan, logika (and/or/not),
/// fungsi type()/int()/float()/str()/bool()/len(), serta perkalian
/// string dengan int (mis. "ab" * 3).
/// TIDAK mendukung: if/else, for/while, def, list, dict, import, dll.
/// ============================================================================

class PyRuntimeError implements Exception {
  final String message;
  PyRuntimeError(this.message);
  @override
  String toString() => message;
}

class PyClassRef {
  final String name;
  PyClassRef(this.name);
}

String pyStr(dynamic v) {
  if (v == null) return 'None';
  if (v is bool) return v ? 'True' : 'False';
  if (v is PyClassRef) return "<class '${v.name}'>";
  if (v is double) return _fmtDouble(v);
  return v.toString();
}

String _fmtDouble(double d) {
  if (d.isNaN || d.isInfinite) return d.toString();
  if (d == d.roundToDouble() && d.abs() < 1e15) {
    return d.toStringAsFixed(1);
  }
  return d.toString();
}

String pyTypeName(dynamic v) {
  if (v is bool) return 'bool';
  if (v is int) return 'int';
  if (v is double) return 'float';
  if (v is String) return 'str';
  if (v == null) return 'NoneType';
  return 'object';
}

class _Tok {
  final String
  type; // num, str, fstr, ident, kw, op, lparen, rparen, comma, eof
  final dynamic value;
  _Tok(this.type, this.value);
}

List<_Tok> _tokenize(String s) {
  final toks = <_Tok>[];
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
      toks.add(_Tok('lparen', '('));
      i++;
      continue;
    }
    if (c == ')') {
      toks.add(_Tok('rparen', ')'));
      i++;
      continue;
    }
    if (c == ',') {
      toks.add(_Tok('comma', ','));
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
      toks.add(_Tok('fstr', buf.toString()));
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
      toks.add(_Tok('str', buf.toString()));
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
      toks.add(_Tok('num', isFloat ? double.parse(numStr) : int.parse(numStr)));
      i = j;
      continue;
    }
    if (RegExp(r'[A-Za-z_]').hasMatch(c)) {
      int j = i;
      while (j < s.length && RegExp(r'[A-Za-z0-9_]').hasMatch(s[j])) {
        j++;
      }
      final word = s.substring(i, j);
      toks.add(_Tok(kwList.contains(word) ? 'kw' : 'ident', word));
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
      toks.add(_Tok('op', matched));
      i += matched.length;
      continue;
    }
    if ('+-*/%<>'.contains(c)) {
      toks.add(_Tok('op', c));
      i++;
      continue;
    }
    // karakter tidak dikenal -> lewati
    i++;
  }
  toks.add(_Tok('eof', null));
  return toks;
}

class PythonSimulator {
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
      error = e is PyRuntimeError ? e.message : 'Terjadi kesalahan: $e';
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
        if (prev == '=' || prev == '!' || prev == '<' || prev == '>') continue;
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
        throw PyRuntimeError('Nama variabel tidak valid: "$name"');
      }
      final v = _ExprParser(_tokenize(exprStr), env, this).parse();
      env[name] = v;
      return;
    }
    // baris tanpa '=' -> dievaluasi sebagai ekspresi (biasanya print(...))
    _ExprParser(_tokenize(line), env, this).parse();
  }
}

class _ExprParser {
  final List<_Tok> toks;
  final Map<String, dynamic> env;
  final PythonSimulator? sim;
  int pos = 0;
  _ExprParser(this.toks, this.env, [this.sim]);

  _Tok get _cur => toks[pos];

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
    throw PyRuntimeError('TypeError: tidak bisa membandingkan tipe data ini');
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
        left = _mul(left, right);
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
        throw PyRuntimeError(
          "NameError: nama '$name' tidak ditemukan. "
          "Pastikan variabel sudah dibuat sebelum dipakai.",
        );
      }
      return env[name];
    }
    throw PyRuntimeError('SyntaxError: ekspresi tidak valid');
  }

  dynamic _callFunc(String name, List<dynamic> args) {
    switch (name) {
      case 'print':
        final parts = args.map((a) => pyStr(a)).toList();
        sim?.output.add(parts.join(' '));
        return null;
      case 'type':
        if (args.isEmpty) throw PyRuntimeError('type() butuh 1 argumen');
        return PyClassRef(pyTypeName(args[0]));
      case 'int':
        return _toInt(args[0]);
      case 'float':
        return _toD(args[0]);
      case 'str':
        return pyStr(args[0]);
      case 'bool':
        return _truthy(args[0]);
      case 'len':
        if (args[0] is String) return (args[0] as String).length;
        throw PyRuntimeError('len() hanya didukung untuk teks di simulasi ini');
      default:
        throw PyRuntimeError(
          "NameError: fungsi '$name' tidak dikenal di simulasi ini",
        );
    }
  }

  dynamic _add(dynamic a, dynamic b) {
    if (a is String && b is String) return a + b;
    if (a is num && b is num) return _numOp(a, b, (x, y) => x + y);
    throw PyRuntimeError(
      'TypeError: tidak bisa menjumlahkan tipe data berbeda',
    );
  }

  /// Mendukung perkalian angka biasa (int/float) DAN perkalian
  /// string dengan int, mis. "ab" * 3 -> "ababab" (seperti Python asli).
  dynamic _mul(dynamic a, dynamic b) {
    if (a is String && b is int) return a * b;
    if (a is int && b is String) return b * a;
    return _numOp(a, b, (x, y) => x * y);
  }

  dynamic _numOp(dynamic a, dynamic b, num Function(num, num) f) {
    if (a is! num || b is! num) {
      throw PyRuntimeError('TypeError: operator ini butuh angka (int/float)');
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
    throw PyRuntimeError('TypeError: tidak bisa dikonversi ke angka');
  }

  int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is double) return v.toInt();
    if (v is bool) return v ? 1 : 0;
    if (v is String) return int.parse(v);
    throw PyRuntimeError('TypeError: tidak bisa dikonversi ke int');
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
        final v = _ExprParser(_tokenize(inner), env, sim).parse();
        buf.write(pyStr(v));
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
/// UI — PLAYGROUND BEBAS (TANPA SOAL)
/// Siswa menulis kode Python sendiri di editor, lalu menekan RUN untuk
/// melihat output. Tidak ada soal/target output, tidak ada validasi benar/
/// salah — murni tempat berlatih & bereksperimen bebas.
/// ============================================================================

class PythonPlaygroundPage extends StatefulWidget {
  const PythonPlaygroundPage({super.key});

  @override
  State<PythonPlaygroundPage> createState() => _PythonPlaygroundPageState();
}

class _PythonPlaygroundPageState extends State<PythonPlaygroundPage> {
  static const String _kodeAwal =
      "# Tulis kode Python kamu di sini, lalu tekan RUN\n"
      "nama = \"Dunia\"\n"
      "print(f\"Halo, {nama}!\")\n";

  // Beberapa contoh singkat yang bisa dimuat siswa sebagai titik awal,
  // murni sebagai inspirasi — bukan soal yang harus dijawab.
  static const List<Map<String, String>> _contohKode = [
    {
      'judul': 'Halo Dunia',
      'kode': "nama = \"Dunia\"\nprint(f\"Halo, {nama}!\")\n",
    },
    {
      'judul': 'Hitung Luas Persegi Panjang',
      'kode':
          "panjang = 8\nlebar = 5\nluas = panjang * lebar\n"
          "print(f\"Luas = {luas}\")\n",
    },
    {
      'judul': 'Operator & Tipe Data',
      'kode':
          "a = 17\nb = 5\nprint(a / b)\nprint(a // b)\nprint(a % b)\n"
          "print(type(a))\n",
    },
    {
      'judul': 'Konversi Suhu',
      'kode':
          "celsius = 30\nfahrenheit = celsius * 9 / 5 + 32\n"
          "print(f\"{celsius}°C = {fahrenheit}°F\")\n",
    },
  ];

  late TextEditingController _codeController;
  List<String> _outputLines = [];
  String? _errorText;
  bool _sudahRun = false;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: _kodeAwal);
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _jalankanKode() {
    final sim = PythonSimulator();
    final ok = sim.run(_codeController.text);
    setState(() {
      _sudahRun = true;
      _errorText = ok ? null : sim.error;
      _outputLines = sim.output;
    });
  }

  void _hapusSemua() {
    setState(() {
      _codeController.clear();
      _outputLines = [];
      _errorText = null;
      _sudahRun = false;
    });
  }

  void _muatContoh(String kode) {
    setState(() {
      _codeController.text = kode;
      _outputLines = [];
      _errorText = null;
      _sudahRun = false;
    });
  }

  void _tampilkanContoh(bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E1E2A) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Contoh Kode (opsional)',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF102A62),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih salah satu untuk dimuat ke editor sebagai titik awal.',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 14),
                for (final c in _contohKode)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.code, color: Color(0xFF2149C4)),
                    title: Text(
                      c['judul']!,
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF102A62),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _muatContoh(c['kode']!);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF121218) : const Color(0xFFEFF3FB);
    final cardBg = isDark ? const Color(0xFF1E1E2A) : Colors.white;

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(isDark),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoCard(isDark, cardBg),
                    const SizedBox(height: 16),
                    _buildEditor(),
                    const SizedBox(height: 12),
                    _buildOutputPanel(),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: _hapusSemua,
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Hapus Semua'),
                        ),
                        TextButton.icon(
                          onPressed: () => _tampilkanContoh(isDark),
                          icon: const Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 18,
                          ),
                          label: const Text('Lihat Contoh'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            _buildBottomBar(isDark, cardBg),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF0B1533), const Color(0xFF15275E)]
              : [const Color(0xFF162B6B), const Color(0xFF2149C4)],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Row(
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Playground Python',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Tulis & jalankan kode bebas',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(bool isDark, Color cardBg) {
    final textPrimary = isDark ? Colors.white : const Color(0xFF102A62);
    final textSecondary = isDark ? Colors.grey[300] : const Color(0xFF1B2A4B);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(width: 4, height: 36, color: const Color(0xFF2149C4)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '✍️ Editor Bebas',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ketik kode Python apa saja, lalu tekan RUN untuk melihat '
                  'hasilnya. Tidak ada soal atau target yang harus dicapai — '
                  'ini ruang bebas untuk berlatih dan mencoba-coba.',
                  style: TextStyle(
                    fontSize: 13,
                    color: textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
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
                        minLines: 8,
                        // Mencegah keyboard mobile mengubah tanda kutip
                        // menjadi smart-quote atau meng-kapital huruf
                        // pertama secara otomatis, yang bisa merusak
                        // sintaks Python tanpa disadari pengguna.
                        autocorrect: false,
                        enableSuggestions: false,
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
                  ? Text(
                      _sudahRun
                          ? '(tidak ada output — apakah sudah pakai print()?)'
                          : '>  ',
                      style: const TextStyle(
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
                        else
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
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(bool isDark, Color barBg) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: barBg,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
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
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
          ),
        ),
      ),
    );
  }
}
