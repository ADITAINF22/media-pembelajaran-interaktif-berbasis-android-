import 'dart:math' as math;
import 'package:flutter/material.dart';

/// ============================================================================
/// MODEL SOAL
/// ============================================================================

class SoalCP {
  final int nomor;
  final String kategori;
  final String emoji;
  final String judul;
  final String deskripsi;
  final String starterCode;
  final List<String> expectedOutput;
  final String hint;
  final String kunciJawaban;

  const SoalCP({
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

final List<SoalCP> daftarSoalCP = [
  SoalCP(
    nomor: 1,
    kategori: 'Percabangan',
    emoji: '🚦',
    judul: 'If Sederhana',
    deskripsi:
        "Buat variabel nilai = 80. Jika nilai lebih besar atau sama dengan "
        "75, tampilkan teks 'Lulus'.\n\n"
        "Ingat: baris di dalam blok if HARUS diberi indentasi (4 spasi) "
        "dan baris if diakhiri titik dua (:).",
    starterCode: "# nilai = 80\n# if nilai >= 75:\n#     print(...)\n",
    expectedOutput: const ['Lulus'],
    hint:
        "Format if di Python: if kondisi:\\n    pernyataan (diawali 4 "
        "spasi).",
    kunciJawaban: 'nilai = 80\nif nilai >= 75:\n    print("Lulus")',
  ),
  SoalCP(
    nomor: 2,
    kategori: 'Percabangan',
    emoji: '🔀',
    judul: 'If - Else',
    deskripsi:
        "Buat variabel umur = 16. Jika umur >= 17 tampilkan 'Sudah boleh "
        "punya KTP', jika tidak tampilkan 'Belum boleh punya KTP'.",
    starterCode:
        "# umur = 16\n# if umur >= 17:\n#     print(...)\n# else:\n#     print(...)\n",
    expectedOutput: const ['Belum boleh punya KTP'],
    hint:
        "else: dipakai untuk kondisi yang berlawanan dari if, tanpa "
        "syarat tambahan.",
    kunciJawaban:
        'umur = 16\nif umur >= 17:\n    print("Sudah boleh punya KTP")\nelse:\n    print("Belum boleh punya KTP")',
  ),
  SoalCP(
    nomor: 3,
    kategori: 'Percabangan',
    emoji: '🎯',
    judul: 'If - Elif - Else',
    deskripsi:
        "Buat variabel nilai = 75. Tentukan grade dengan aturan: nilai >= "
        "90 -> 'A', nilai >= 80 -> 'B', nilai >= 70 -> 'C', selain itu -> "
        "'D'. Tampilkan grade-nya.",
    starterCode:
        "# nilai = 75\n# if nilai >= 90:\n#     ...\n# elif nilai >= 80:\n#     ...\n# elif nilai >= 70:\n#     ...\n# else:\n#     ...\n",
    expectedOutput: const ['C'],
    hint:
        "elif dicek berurutan dari atas. Begitu satu kondisi cocok, "
        "yang di bawahnya tidak dicek lagi.",
    kunciJawaban:
        'nilai = 75\nif nilai >= 90:\n    print("A")\nelif nilai >= 80:\n    print("B")\nelif nilai >= 70:\n    print("C")\nelse:\n    print("D")',
  ),
  SoalCP(
    nomor: 4,
    kategori: 'Perulangan',
    emoji: '🔁',
    judul: 'For Loop dengan range()',
    deskripsi:
        "Gunakan for dan range(1, 6) untuk menampilkan angka 1 sampai 5 "
        "berurutan, masing-masing di baris baru.",
    starterCode: "# for i in range(1, 6):\n#     print(i)\n",
    expectedOutput: const ['1', '2', '3', '4', '5'],
    hint:
        "range(1, 6) menghasilkan urutan 1, 2, 3, 4, 5 — angka terakhir "
        "(6) TIDAK ikut.",
    kunciJawaban: 'for i in range(1, 6):\n    print(i)',
  ),
  SoalCP(
    nomor: 5,
    kategori: 'Perulangan',
    emoji: '⏭️',
    judul: 'For Loop dengan Step',
    deskripsi:
        "Gunakan for dan range(0, 10, 2) untuk menampilkan bilangan genap "
        "dari 0 sampai 8.",
    starterCode: "# for i in range(0, 10, 2):\n#     print(i)\n",
    expectedOutput: const ['0', '2', '4', '6', '8'],
    hint:
        "Argumen ketiga pada range(mulai, batas, langkah) adalah "
        "loncatannya. range(0, 10, 2) meloncat 2 setiap kali.",
    kunciJawaban: 'for i in range(0, 10, 2):\n    print(i)',
  ),
  SoalCP(
    nomor: 6,
    kategori: 'Perulangan',
    emoji: '⏳',
    judul: 'While Loop',
    deskripsi:
        "Buat variabel n = 5. Gunakan while untuk menampilkan hitung "
        "mundur dari 5 sampai 1, lalu kurangi n sebanyak 1 setiap kali "
        "perulangan berjalan.",
    starterCode: "# n = 5\n# while n > 0:\n#     print(n)\n#     n = n - 1\n",
    expectedOutput: const ['5', '4', '3', '2', '1'],
    hint:
        "Jangan lupa mengurangi n di dalam blok while, kalau tidak "
        "perulangan akan berjalan selamanya (infinite loop).",
    kunciJawaban: 'n = 5\nwhile n > 0:\n    print(n)\n    n = n - 1',
  ),
  SoalCP(
    nomor: 7,
    kategori: 'Kombinasi',
    emoji: '➕',
    judul: 'Akumulasi dengan For',
    deskripsi:
        "Buat variabel total = 0. Gunakan for dan range(1, 6) untuk "
        "menjumlahkan angka 1 sampai 5 ke variabel total (gunakan total += "
        "i), lalu tampilkan hasil akhirnya di luar loop.",
    starterCode:
        "# total = 0\n# for i in range(1, 6):\n#     total += i\n# print(total)\n",
    expectedOutput: const ['15'],
    hint:
        "total += i sama dengan total = total + i. Baris print(total) "
        "harus SEJAJAR dengan for, bukan di dalamnya.",
    kunciJawaban:
        'total = 0\nfor i in range(1, 6):\n    total += i\nprint(total)',
  ),
  SoalCP(
    nomor: 8,
    kategori: 'Kombinasi',
    emoji: '🧩',
    judul: 'If di Dalam For',
    deskripsi:
        "Gunakan for dan range(1, 6) untuk memeriksa setiap angka dari 1 "
        "sampai 5. Tampilkan angka tersebut HANYA jika genap (gunakan if "
        "di dalam for).",
    starterCode:
        "# for i in range(1, 6):\n#     if i % 2 == 0:\n#         print(i)\n",
    expectedOutput: const ['2', '4'],
    hint:
        "if di dalam for butuh indentasi dua tingkat (8 spasi) untuk "
        "print di dalamnya.",
    kunciJawaban: 'for i in range(1, 6):\n    if i % 2 == 0:\n        print(i)',
  ),
  SoalCP(
    nomor: 9,
    kategori: 'Kombinasi',
    emoji: '🛑',
    judul: 'Menghentikan Loop dengan Break',
    deskripsi:
        "Gunakan for dan range(1, 50) untuk mencari bilangan PERTAMA yang "
        "habis dibagi 7. Begitu ketemu, tampilkan angkanya lalu hentikan "
        "perulangan dengan break.",
    starterCode:
        "# for i in range(1, 50):\n#     if i % 7 == 0:\n#         print(i)\n#         break\n",
    expectedOutput: const ['7'],
    hint:
        "break langsung menghentikan loop saat ini juga, jadi angka "
        "kelipatan 7 berikutnya tidak akan diperiksa lagi.",
    kunciJawaban:
        'for i in range(1, 50):\n    if i % 7 == 0:\n        print(i)\n        break',
  ),
  SoalCP(
    nomor: 10,
    kategori: 'Kombinasi',
    emoji: '⏩',
    judul: 'Melewati Iterasi dengan Continue',
    deskripsi:
        "Gunakan for dan range(1, 6) untuk menampilkan angka 1 sampai 5, "
        "tapi lewati angka 3 menggunakan continue (angka 3 tidak boleh "
        "muncul di output).",
    starterCode:
        "# for i in range(1, 6):\n#     if i == 3:\n#         continue\n#     print(i)\n",
    expectedOutput: const ['1', '2', '4', '5'],
    hint:
        "continue melompat langsung ke iterasi berikutnya, jadi "
        "print(i) di bawahnya dilewati khusus untuk i == 3.",
    kunciJawaban:
        'for i in range(1, 6):\n    if i == 3:\n        continue\n    print(i)',
  ),
];

/// ============================================================================
/// EXPRESSION HELPERS (dipakai bareng oleh parser ekspresi & assignment
/// majemuk seperti +=, -=, dst)
/// ============================================================================

class PyRuntimeErrorCP implements Exception {
  final String message;
  PyRuntimeErrorCP(this.message);
  @override
  String toString() => message;
}

class PyClassRefCP {
  final String name;
  PyClassRefCP(this.name);
}

String pyStrCP(dynamic v) {
  if (v == null) return 'None';
  if (v is bool) return v ? 'True' : 'False';
  if (v is PyClassRefCP) return "<class '${v.name}'>";
  if (v is double) return _fmtDoubleCP(v);
  return v.toString();
}

String _fmtDoubleCP(double d) {
  if (d.isNaN || d.isInfinite) return d.toString();
  if (d == d.roundToDouble() && d.abs() < 1e15) {
    return d.toStringAsFixed(1);
  }
  return d.toString();
}

String pyTypeNameCP(dynamic v) {
  if (v is bool) return 'bool';
  if (v is int) return 'int';
  if (v is double) return 'float';
  if (v is String) return 'str';
  if (v == null) return 'NoneType';
  return 'object';
}

bool pyTruthyCP(dynamic v) {
  if (v == null) return false;
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) return v.isNotEmpty;
  return true;
}

double toDoubleCP(dynamic v) {
  if (v is int) return v.toDouble();
  if (v is double) return v;
  if (v is bool) return v ? 1.0 : 0.0;
  if (v is String) return double.parse(v);
  throw PyRuntimeErrorCP('TypeError: tidak bisa dikonversi ke angka');
}

int toIntCP(dynamic v) {
  if (v is int) return v;
  if (v is double) return v.toInt();
  if (v is bool) return v ? 1 : 0;
  if (v is String) return int.parse(v);
  throw PyRuntimeErrorCP('TypeError: tidak bisa dikonversi ke int');
}

dynamic numOpCP(dynamic a, dynamic b, num Function(num, num) f) {
  if (a is! num || b is! num) {
    throw PyRuntimeErrorCP('TypeError: operator ini butuh angka (int/float)');
  }
  final r = f(a, b);
  if (a is int && b is int) return r.toInt();
  return r.toDouble();
}

dynamic addCP(dynamic a, dynamic b) {
  if (a is String && b is String) return a + b;
  if (a is num && b is num) return numOpCP(a, b, (x, y) => x + y);
  throw PyRuntimeErrorCP(
    'TypeError: tidak bisa menjumlahkan tipe data berbeda',
  );
}

dynamic floordivCP(dynamic a, dynamic b) {
  final r = (toDoubleCP(a) / toDoubleCP(b)).floor();
  if (a is int && b is int) return r;
  return r.toDouble();
}

dynamic modCP(dynamic a, dynamic b) {
  final da = toDoubleCP(a), db = toDoubleCP(b);
  final r = da - (da / db).floor() * db;
  if (a is int && b is int) return r.round();
  return r;
}

/// ============================================================================
/// TOKENIZER (untuk ekspresi: nilai, variabel, operator, pemanggilan fungsi)
/// ============================================================================

class _TokCP {
  final String type;
  final dynamic value;
  _TokCP(this.type, this.value);
}

List<_TokCP> _tokenizeCP(String s) {
  final toks = <_TokCP>[];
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
      toks.add(_TokCP('lparen', '('));
      i++;
      continue;
    }
    if (c == ')') {
      toks.add(_TokCP('rparen', ')'));
      i++;
      continue;
    }
    if (c == ',') {
      toks.add(_TokCP('comma', ','));
      i++;
      continue;
    }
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
      toks.add(_TokCP('fstr', buf.toString()));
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
      toks.add(_TokCP('str', buf.toString()));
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
        _TokCP('num', isFloat ? double.parse(numStr) : int.parse(numStr)),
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
      toks.add(_TokCP(kwList.contains(word) ? 'kw' : 'ident', word));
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
      toks.add(_TokCP('op', matched));
      i += matched.length;
      continue;
    }
    if ('+-*/%<>'.contains(c)) {
      toks.add(_TokCP('op', c));
      i++;
      continue;
    }
    i++;
  }
  toks.add(_TokCP('eof', null));
  return toks;
}

/// ============================================================================
/// EXPRESSION PARSER (dipakai untuk mengevaluasi satu ekspresi: kondisi if,
/// argumen range(), sisi kanan assignment, isi print(), dll.)
/// ============================================================================

class _ExprParserCP {
  final List<_TokCP> toks;
  final Map<String, dynamic> env;
  final PythonSimulatorCP? sim;
  int pos = 0;
  _ExprParserCP(this.toks, this.env, [this.sim]);

  _TokCP get _cur => toks[pos];

  dynamic parse() => _orExpr();

  dynamic _orExpr() {
    var left = _andExpr();
    while (_cur.type == 'kw' && _cur.value == 'or') {
      pos++;
      final right = _andExpr();
      left = pyTruthyCP(left) ? left : right;
    }
    return left;
  }

  dynamic _andExpr() {
    var left = _notExpr();
    while (_cur.type == 'kw' && _cur.value == 'and') {
      pos++;
      final right = _notExpr();
      left = pyTruthyCP(left) ? right : left;
    }
    return left;
  }

  dynamic _notExpr() {
    if (_cur.type == 'kw' && _cur.value == 'not') {
      pos++;
      return !pyTruthyCP(_notExpr());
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
    throw PyRuntimeErrorCP('TypeError: tidak bisa membandingkan tipe data ini');
  }

  dynamic _arith() {
    var left = _term();
    while (_cur.type == 'op' && (_cur.value == '+' || _cur.value == '-')) {
      final op = _cur.value;
      pos++;
      final right = _term();
      left = op == '+'
          ? addCP(left, right)
          : numOpCP(left, right, (a, b) => a - b);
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
        left = numOpCP(left, right, (a, b) => a * b);
      } else if (op == '/') {
        left = toDoubleCP(left) / toDoubleCP(right);
      } else if (op == '//') {
        left = floordivCP(left, right);
      } else if (op == '%') {
        left = modCP(left, right);
      }
    }
    return left;
  }

  dynamic _power() {
    final left = _unary();
    if (_cur.type == 'op' && _cur.value == '**') {
      pos++;
      final right = _power();
      final result = math.pow(toDoubleCP(left), toDoubleCP(right));
      if (left is int && right is int && right >= 0) return result.toInt();
      return result.toDouble();
    }
    return left;
  }

  dynamic _unary() {
    if (_cur.type == 'op' && _cur.value == '-') {
      pos++;
      final v = _unary();
      return v is int ? -v : -toDoubleCP(v);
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
        throw PyRuntimeErrorCP(
          "NameError: nama '$name' tidak ditemukan. "
          "Pastikan variabel sudah dibuat sebelum dipakai.",
        );
      }
      return env[name];
    }
    throw PyRuntimeErrorCP('SyntaxError: ekspresi tidak valid');
  }

  dynamic _callFunc(String name, List<dynamic> args) {
    switch (name) {
      case 'print':
        final parts = args.map((a) => pyStrCP(a)).toList();
        sim?.output.add(parts.join(' '));
        return null;
      case 'type':
        if (args.isEmpty) throw PyRuntimeErrorCP('type() butuh 1 argumen');
        return PyClassRefCP(pyTypeNameCP(args[0]));
      case 'int':
        return toIntCP(args[0]);
      case 'float':
        return toDoubleCP(args[0]);
      case 'str':
        return pyStrCP(args[0]);
      case 'bool':
        return pyTruthyCP(args[0]);
      case 'len':
        if (args[0] is String) return (args[0] as String).length;
        throw PyRuntimeErrorCP(
          'len() hanya didukung untuk teks di simulasi ini',
        );
      case 'range':
        throw PyRuntimeErrorCP(
          'range() di simulasi ini hanya boleh dipakai langsung setelah '
          '"for ... in", contoh: for i in range(5):',
        );
      default:
        throw PyRuntimeErrorCP(
          "NameError: fungsi '$name' tidak dikenal di simulasi ini",
        );
    }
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
        final v = _ExprParserCP(_tokenizeCP(inner), env, sim).parse();
        buf.write(pyStrCP(v));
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
/// STATEMENT AST — hasil parsing baris-baris kode jadi struktur blok
/// ============================================================================

abstract class StmtCP {}

class SimpleStmtCP extends StmtCP {
  final String content;
  final int lineNo;
  SimpleStmtCP(this.content, this.lineNo);
}

class IfBranchCP {
  final String cond;
  final List<StmtCP> body;
  IfBranchCP(this.cond, this.body);
}

class IfStmtCP extends StmtCP {
  final List<IfBranchCP> branches;
  final List<StmtCP> elseBody;
  IfStmtCP(this.branches, this.elseBody);
}

class ForStmtCP extends StmtCP {
  final String varName;
  final String iterExpr;
  final List<StmtCP> body;
  ForStmtCP(this.varName, this.iterExpr, this.body);
}

class WhileStmtCP extends StmtCP {
  final String condStr;
  final List<StmtCP> body;
  WhileStmtCP(this.condStr, this.body);
}

class BreakStmtCP extends StmtCP {}

class ContinueStmtCP extends StmtCP {}

class PassStmtCP extends StmtCP {}

/// ============================================================================
/// BLOCK PARSER — mengubah baris + indentasi jadi pohon StmtCP
/// ============================================================================

class _LineCP {
  final int indent;
  final String content;
  final int lineNo;
  _LineCP(this.indent, this.content, this.lineNo);
}

class _BlockParserCP {
  final List<_LineCP> lines;
  int pos = 0;
  _BlockParserCP(this.lines);

  bool get _atEnd => pos >= lines.length;
  _LineCP get _cur => lines[pos];

  List<StmtCP> parseBlock(int indent) {
    final stmts = <StmtCP>[];
    while (!_atEnd && _cur.indent == indent) {
      stmts.add(_parseStatement(indent));
    }
    return stmts;
  }

  List<StmtCP> _parseChildBlock(int parentIndent) {
    if (_atEnd || _cur.indent <= parentIndent) {
      final where = _atEnd ? 'akhir kode' : 'baris ${_cur.lineNo}';
      throw PyRuntimeErrorCP(
        'IndentationError: butuh blok kode yang di-indent (4 spasi) '
        'setelah tanda ":" — cek di sekitar $where.',
      );
    }
    final childIndent = _cur.indent;
    return parseBlock(childIndent);
  }

  StmtCP _parseStatement(int indent) {
    final line = _cur;
    final content = line.content;
    if (content == 'break') {
      pos++;
      return BreakStmtCP();
    }
    if (content == 'continue') {
      pos++;
      return ContinueStmtCP();
    }
    if (content == 'pass') {
      pos++;
      return PassStmtCP();
    }
    if (content.startsWith('if ') && content.endsWith(':')) {
      return _parseIf(indent);
    }
    if (content.startsWith('for ') && content.endsWith(':')) {
      return _parseFor(indent);
    }
    if (content.startsWith('while ') && content.endsWith(':')) {
      return _parseWhile(indent);
    }
    if (content.startsWith('elif ') || content == 'else:') {
      throw PyRuntimeErrorCP(
        'SyntaxError: "elif"/"else" di baris ${line.lineNo} tidak punya '
        'pasangan "if" sebelumnya, atau indentasinya tidak sejajar dengan '
        'if-nya.',
      );
    }
    pos++;
    return SimpleStmtCP(content, line.lineNo);
  }

  StmtCP _parseIf(int indent) {
    final branches = <IfBranchCP>[];
    final condStr = _cur.content.substring(3, _cur.content.length - 1).trim();
    pos++;
    final body = _parseChildBlock(indent);
    branches.add(IfBranchCP(condStr, body));
    while (!_atEnd &&
        _cur.indent == indent &&
        _cur.content.startsWith('elif ') &&
        _cur.content.endsWith(':')) {
      final elifCond = _cur.content
          .substring(5, _cur.content.length - 1)
          .trim();
      pos++;
      final elifBody = _parseChildBlock(indent);
      branches.add(IfBranchCP(elifCond, elifBody));
    }
    List<StmtCP> elseBody = [];
    if (!_atEnd && _cur.indent == indent && _cur.content == 'else:') {
      pos++;
      elseBody = _parseChildBlock(indent);
    }
    return IfStmtCP(branches, elseBody);
  }

  StmtCP _parseFor(int indent) {
    final content = _cur.content;
    final inner = content.substring(4, content.length - 1).trim();
    final inIdx = inner.indexOf(' in ');
    if (inIdx == -1) {
      throw PyRuntimeErrorCP(
        'SyntaxError: format for harus "for variabel in range(...):" '
        '(baris ${_cur.lineNo})',
      );
    }
    final varName = inner.substring(0, inIdx).trim();
    final iterExpr = inner.substring(inIdx + 4).trim();
    if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(varName)) {
      throw PyRuntimeErrorCP(
        'SyntaxError: nama variabel loop tidak valid: "$varName"',
      );
    }
    pos++;
    final body = _parseChildBlock(indent);
    return ForStmtCP(varName, iterExpr, body);
  }

  StmtCP _parseWhile(int indent) {
    final content = _cur.content;
    final condStr = content.substring(6, content.length - 1).trim();
    pos++;
    final body = _parseChildBlock(indent);
    return WhileStmtCP(condStr, body);
  }
}

/// ============================================================================
/// SIGNAL UNTUK break / continue
/// ============================================================================

class _BreakSignalCP implements Exception {}

class _ContinueSignalCP implements Exception {}

/// ============================================================================
/// EKSEKUTOR — menjalankan pohon StmtCP
/// ============================================================================

class PythonSimulatorCP {
  final Map<String, dynamic> env = {};
  final List<String> output = [];
  String? error;

  static const int _maxSteps = 20000;
  int _steps = 0;

  bool run(String code) {
    env.clear();
    output.clear();
    error = null;
    _steps = 0;
    try {
      final lines = _buildLines(code);
      if (lines.isEmpty) return true;
      final parser = _BlockParserCP(lines);
      final stmts = parser.parseBlock(0);
      if (parser.pos != lines.length) {
        final bad = lines[parser.pos];
        throw PyRuntimeErrorCP(
          'IndentationError: indentasi tidak konsisten di baris '
          '${bad.lineNo} ("${bad.content}").',
        );
      }
      _execBlock(stmts);
      return true;
    } catch (e) {
      if (e is PyRuntimeErrorCP) {
        error = e.message;
      } else if (e is _BreakSignalCP) {
        error = 'SyntaxError: "break" dipakai di luar perulangan.';
      } else if (e is _ContinueSignalCP) {
        error = 'SyntaxError: "continue" dipakai di luar perulangan.';
      } else {
        error = 'Terjadi kesalahan: $e';
      }
      return false;
    }
  }

  List<_LineCP> _buildLines(String code) {
    final rawLines = code.split('\n');
    final result = <_LineCP>[];
    for (int i = 0; i < rawLines.length; i++) {
      final withoutTabs = rawLines[i].replaceAll('\t', '    ');
      final stripped = _stripComment(withoutTabs);
      if (stripped.trim().isEmpty) continue;
      final indent = stripped.length - stripped.trimLeft().length;
      result.add(_LineCP(indent, stripped.trim(), i + 1));
    }
    return result;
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

  void _execBlock(List<StmtCP> stmts) {
    for (final s in stmts) {
      _execStmt(s);
    }
  }

  void _execStmt(StmtCP s) {
    _steps++;
    if (_steps > _maxSteps) {
      throw PyRuntimeErrorCP(
        'RuntimeError: kode berjalan terlalu lama (kemungkinan infinite '
        'loop). Cek lagi kondisi while/for kamu, apakah bisa berhenti?',
      );
    }
    if (s is SimpleStmtCP) {
      _execLine(s.content);
    } else if (s is IfStmtCP) {
      for (final branch in s.branches) {
        if (_evalCond(branch.cond)) {
          _execBlock(branch.body);
          return;
        }
      }
      _execBlock(s.elseBody);
    } else if (s is ForStmtCP) {
      final items = _evalRangeList(s.iterExpr);
      for (final item in items) {
        env[s.varName] = item;
        try {
          _execBlock(s.body);
        } on _ContinueSignalCP {
          continue;
        } on _BreakSignalCP {
          break;
        }
      }
    } else if (s is WhileStmtCP) {
      while (_evalCond(s.condStr)) {
        _steps++;
        if (_steps > _maxSteps) {
          throw PyRuntimeErrorCP(
            'RuntimeError: kode berjalan terlalu lama (kemungkinan '
            'infinite loop). Cek lagi kondisi while kamu, apakah bisa '
            'berhenti?',
          );
        }
        try {
          _execBlock(s.body);
        } on _ContinueSignalCP {
          continue;
        } on _BreakSignalCP {
          break;
        }
      }
    } else if (s is BreakStmtCP) {
      throw _BreakSignalCP();
    } else if (s is ContinueStmtCP) {
      throw _ContinueSignalCP();
    } else if (s is PassStmtCP) {
      // tidak melakukan apa-apa
    }
  }

  bool _evalCond(String condStr) {
    final v = _ExprParserCP(_tokenizeCP(condStr), env, this).parse();
    return pyTruthyCP(v);
  }

  int _evalExprToInt(String s) {
    final v = _ExprParserCP(_tokenizeCP(s), env, this).parse();
    return toIntCP(v);
  }

  List<String> _splitTopLevelCommas(String s) {
    final parts = <String>[];
    int depth = 0;
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final c = s[i];
      if (c == '(') depth++;
      if (c == ')') depth--;
      if (c == ',' && depth == 0) {
        parts.add(buf.toString());
        buf.clear();
      } else {
        buf.write(c);
      }
    }
    if (buf.toString().trim().isNotEmpty || parts.isNotEmpty) {
      parts.add(buf.toString());
    }
    return parts;
  }

  List<int> _evalRangeList(String expr) {
    final trimmed = expr.trim();
    if (!trimmed.startsWith('range(') || !trimmed.endsWith(')')) {
      throw PyRuntimeErrorCP(
        'SyntaxError: for di simulasi ini hanya mendukung range(...), '
        'contoh: for i in range(5):',
      );
    }
    final inner = trimmed.substring(6, trimmed.length - 1);
    final argParts = _splitTopLevelCommas(inner);
    final args = argParts.map((a) => _evalExprToInt(a.trim())).toList();
    int start = 0, stop, step = 1;
    if (args.length == 1) {
      stop = args[0];
    } else if (args.length == 2) {
      start = args[0];
      stop = args[1];
    } else if (args.length == 3) {
      start = args[0];
      stop = args[1];
      step = args[2];
    } else {
      throw PyRuntimeErrorCP('TypeError: range() butuh 1 sampai 3 argumen');
    }
    if (step == 0) {
      throw PyRuntimeErrorCP('ValueError: range() tidak boleh punya step 0');
    }
    final result = <int>[];
    if (step > 0) {
      for (int v = start; v < stop; v += step) {
        result.add(v);
      }
    } else {
      for (int v = start; v > stop; v += step) {
        result.add(v);
      }
    }
    return result;
  }

  static const List<String> _compoundOps = ['//=', '+=', '-=', '*=', '%='];

  ({int index, String op})? _findCompoundAssign(String s) {
    bool inS = false, inD = false;
    for (int i = 0; i < s.length; i++) {
      final c = s[i];
      if (c == "'" && !inD) inS = !inS;
      if (c == '"' && !inS) inD = !inD;
      if (inS || inD) continue;
      for (final op in _compoundOps) {
        if (s.startsWith(op, i)) {
          return (index: i, op: op);
        }
      }
    }
    return null;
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
        if (next == '=') continue;
        if (prev == '=' || prev == '!' || prev == '<' || prev == '>') continue;
        return i;
      }
    }
    return -1;
  }

  void _execLine(String line) {
    final compound = _findCompoundAssign(line);
    if (compound != null) {
      final name = line.substring(0, compound.index).trim();
      final opSym = compound.op.substring(0, compound.op.length - 1);
      final exprStr = line
          .substring(compound.index + compound.op.length)
          .trim();
      if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) {
        throw PyRuntimeErrorCP('Nama variabel tidak valid: "$name"');
      }
      if (!env.containsKey(name)) {
        throw PyRuntimeErrorCP(
          "NameError: nama '$name' tidak ditemukan. Pastikan variabel "
          "sudah dibuat sebelum dipakai '$opSym='.",
        );
      }
      final rhs = _ExprParserCP(_tokenizeCP(exprStr), env, this).parse();
      final current = env[name];
      dynamic result;
      switch (opSym) {
        case '+':
          result = addCP(current, rhs);
          break;
        case '-':
          result = numOpCP(current, rhs, (a, b) => a - b);
          break;
        case '*':
          result = numOpCP(current, rhs, (a, b) => a * b);
          break;
        case '//':
          result = floordivCP(current, rhs);
          break;
        case '%':
          result = modCP(current, rhs);
          break;
        default:
          throw PyRuntimeErrorCP(
            'Operator "$opSym=" belum didukung di simulasi ini',
          );
      }
      env[name] = result;
      return;
    }

    final eqIdx = _findAssignEq(line);
    if (eqIdx != -1) {
      final name = line.substring(0, eqIdx).trim();
      final exprStr = line.substring(eqIdx + 1).trim();
      if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) {
        throw PyRuntimeErrorCP('Nama variabel tidak valid: "$name"');
      }
      final v = _ExprParserCP(_tokenizeCP(exprStr), env, this).parse();
      env[name] = v;
      return;
    }

    _ExprParserCP(_tokenizeCP(line), env, this).parse();
  }
}

/// ============================================================================
/// UI
/// ============================================================================

class KontrolProgramPage extends StatefulWidget {
  const KontrolProgramPage({super.key});

  @override
  State<KontrolProgramPage> createState() => _KontrolProgramPageState();
}

class _KontrolProgramPageState extends State<KontrolProgramPage> {
  int _index = 0;
  int _bintang = 0;
  int _hintTersisa = 3;

  late TextEditingController _codeController;
  List<String> _outputLines = [];
  String? _errorText;
  bool? _benar;

  SoalCP get _soal => daftarSoalCP[_index];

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
      _codeController.text = daftarSoalCP[i].starterCode;
      _outputLines = [];
      _errorText = null;
      _benar = null;
    });
  }

  void _jalankanKode() {
    final sim = PythonSimulatorCP();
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
    final isTerakhir = _index == daftarSoalCP.length - 1;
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
    final total = daftarSoalCP.length;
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
          colors: [Color(0xFF0B5D4B), Color(0xFF13A87E)],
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
                child: const Icon(Icons.repeat, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Perulangan & Percabangan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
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
                        'STRUKTUR KONTROL',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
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
              Container(width: 4, height: 20, color: const Color(0xFF13A87E)),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE1F6EE),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'SOAL ${_soal.nomor} · ${_soal.kategori}',
                  style: const TextStyle(
                    color: Color(0xFF0B5D4B),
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
              color: Color(0xFF0B3B30),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _soal.deskripsi,
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF1B2A24),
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
                  const Spacer(),
                  const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: Text(
                      'gunakan 4 spasi untuk indentasi',
                      style: TextStyle(color: Colors.white24, fontSize: 11),
                    ),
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
                  backgroundColor: const Color(0xFF0B5D4B),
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
