import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_markdown/flutter_markdown.dart';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:media_pembelajaran/Siswa/pertanyaan.dart';

// Ganti dengan API key Gemini kamu
// Dapatkan gratis di: https://aistudio.google.com/app/apikey
//
// ⚠️ PENTING: jangan hardcode API key langsung di kode client seperti ini
// untuk aplikasi yang akan didistribusikan — key bisa diekstrak dari APK.
// Sebaiknya panggilan ke Gemini API dilakukan lewat backend/Cloud Function,
// bukan langsung dari aplikasi Flutter.
final String _geminiApiKey = dotenv.env['GCP_API_KEY'] ?? '';

// ═══════════════════════════════════════════════════════════════
//  PALET WARNA — tema "code editor gelap"
// ═══════════════════════════════════════════════════════════════
class ChatColors {
  static const bgDeep = Color(0xFF0B0E1A); // latar utama
  static const bgPanel = Color(0xFF13182B); // bubble AI / panel
  static const bgInput = Color(0xFF181D33); // input field
  static const border = Color(0xFF252B47); // garis tipis
  static const accentBlue = Color(0xFF5B8DFF); // aksen utama
  static const accentMint = Color(0xFF7CF5C4); // aksen sukses/online
  static const accentViolet = Color(
    0xFF7C5BFF,
  ); // aksen variasi (header/avatar)
  static const textPrimary = Color(0xFFF5F7FF);
  static const textSecondary = Color(0xFF8B93B8);
  static const codeBg = Color(0xFF090B14); // latar code block
}

// ── Model pesan ────────────────────────────────────────────────────
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;

  ChatMessage({required this.text, required this.isUser, required this.time});
}

// ── Halaman Chatbot ────────────────────────────────────────────────
class ChatbotPage extends StatefulWidget {
  const ChatbotPage({super.key});

  @override
  State<ChatbotPage> createState() => _ChatbotPageState();
}

class _ChatbotPageState extends State<ChatbotPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final List<ChatMessage> _messages = [];
  final List<Map<String, dynamic>> _history = [];
  final QuestionCacheService _cacheService = QuestionCacheService();
  bool _isLoading = false;
  bool _hasText = false;

  static const String _greeting =
      "Halo! Saya asisten belajar pemrograman kamu.\n\nSilakan tanyakan apa saja tentang materi pemrograman dasar — variabel, percabangan, perulangan, fungsi, atau struktur data. 🚀";

  // Template balasan untuk pertanyaan yang JELAS di luar topik
  // (diblokir di client, tidak sampai panggil API Gemini).
  static const String _offTopicTemplate =
      "Maaf, aku cuma bisa bantu soal pemrograman dasar ya — seperti "
      "variabel, percabangan, perulangan, fungsi, atau struktur data. "
      "Yuk tanya seputar itu! 😊";

  @override
  void initState() {
    super.initState();
    _messages.add(
      ChatMessage(text: _greeting, isUser: false, time: DateTime.now()),
    );
    _controller.addListener(() {
      final hasText = _controller.text.trim().isNotEmpty;
      if (hasText != _hasText) setState(() => _hasText = hasText);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isLoading) return;
    _controller.clear();

    setState(() {
      _messages.add(
        ChatMessage(text: text, isUser: true, time: DateTime.now()),
      );
      _isLoading = true;
    });
    _scrollToBottom();

    final topicResult = TopicGuard.classify(text);

    // ── LANGKAH 0: HARD BLOCK — jelas di luar topik, tidak panggil API ──
    if (topicResult == TopicResult.offTopic) {
      setState(() {
        _messages.add(
          ChatMessage(
            text: _offTopicTemplate,
            isUser: false,
            time: DateTime.now(),
          ),
        );
        _isLoading = false;
      });
      _scrollToBottom();
      return;
    }

    // ── LANGKAH 1: Cek cache Firestore dulu (standar ketat) ──────
    final cachedAnswer = await _cacheService.getCachedAnswer(text);
    if (cachedAnswer != null) {
      _history.add({
        "role": "user",
        "parts": [
          {"text": text},
        ],
      });
      _history.add({
        "role": "model",
        "parts": [
          {"text": cachedAnswer},
        ],
      });
      setState(() {
        _messages.add(
          ChatMessage(text: cachedAnswer, isUser: false, time: DateTime.now()),
        );
        _isLoading = false;
      });
      _scrollToBottom();
      return;
    }

    // ── LANGKAH 2: Tidak ada di cache -> panggil API Gemini ──────
    _history.add({
      "role": "user",
      "parts": [
        {"text": text},
      ],
    });

    final isAmbiguous = topicResult == TopicResult.ambiguous;
    final topicReminder = !isAmbiguous
        ? ""
        : " PENTING: pertanyaan siswa kali ini kurang jelas apakah "
              "termasuk topik pemrograman dasar. Jika memang TIDAK "
              "berkaitan sama sekali dengan pemrograman dasar, JANGAN "
              "jawab isi pertanyaannya. Tolak dengan sopan di awal dan "
              "arahkan siswa kembali ke topik pemrograman dasar.";

    try {
      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent?key=$_geminiApiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "system_instruction": {
            "parts": [
              {
                "text":
                    "Kamu adalah asisten belajar pemrograman dasar yang ramah dan sabar. "
                    "ATURAN KETAT:\n"
                    "1. HANYA jawab pertanyaan tentang: variabel, tipe data, percabangan, "
                    "perulangan, fungsi, struktur data dasar, dan konsep pemrograman dasar lainnya.\n"
                    "2. Jika pertanyaan di luar topik tersebut (misal: kehidupan pribadi, "
                    "topik non-teknis, hiburan, dll), TOLAK dengan sopan TANPA menjawab isi "
                    "pertanyaannya sama sekali. Cukup katakan kamu asisten khusus pemrograman "
                    "dasar, lalu ajak siswa bertanya hal terkait itu.\n"
                    "3. Jangan menjawab sebagian dulu baru menolak — tolak di awal jika "
                    "memang di luar topik.\n"
                    "Jawab dalam Bahasa Indonesia dengan jelas dan mudah dipahami siswa pemula. "
                    "Gunakan contoh kode dengan format markdown code block (```bahasa) jika diperlukan."
                    "$topicReminder",
              },
            ],
          },
          "contents": _history,
          "generationConfig": {"temperature": 0.7, "maxOutputTokens": 1024},
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final replyText =
            data['candidates'][0]['content']['parts'][0]['text'] as String;
        _history.add({
          "role": "model",
          "parts": [
            {"text": replyText},
          ],
        });
        setState(() {
          _messages.add(
            ChatMessage(text: replyText, isUser: false, time: DateTime.now()),
          );
          _isLoading = false;
        });

        // Cache hanya kalau memang jelas onTopic, biar cache tidak
        // ketularan jawaban dari pertanyaan yang lolos lewat jalur ambiguous.
        if (topicResult == TopicResult.onTopic) {
          _cacheService.saveAnswer(question: text, answer: replyText);
        }
      } else if (response.statusCode == 429) {
        // ── Kuota API Gemini habis ──────────────────────────────
        // Jangan langsung menyerah dengan pesan error generik.
        // Coba cari jawaban di Firestore dengan standar kemiripan
        // yang lebih longgar dari pengecekan cache normal, supaya
        // siswa tetap punya peluang dapat jawaban yang relevan.
        _history.removeLast();

        final fallbackAnswer = await _cacheService.getRelaxedFallbackAnswer(
          text,
        );

        setState(() {
          if (fallbackAnswer != null) {
            _messages.add(
              ChatMessage(
                text:
                    "⚠️ Kuota AI harian sudah habis, tapi aku menemukan "
                    "jawaban serupa dari pertanyaan sebelumnya:\n\n"
                    "$fallbackAnswer",
                isUser: false,
                time: DateTime.now(),
              ),
            );
          } else {
            _messages.add(
              ChatMessage(
                text:
                    "Maaf, kuota AI harian sudah habis dan aku belum "
                    "menemukan jawaban serupa untuk pertanyaan ini di "
                    "riwayat sebelumnya. Coba lagi besok, atau tanyakan "
                    "dengan kata-kata yang berbeda ya. 🙏",
                isUser: false,
                time: DateTime.now(),
              ),
            );
          }
          _isLoading = false;
        });
      } else {
        final error = jsonDecode(response.body);
        final errMsg =
            error['error']?['message'] ?? 'Terjadi kesalahan. Coba lagi.';
        _history.removeLast();
        setState(() {
          _messages.add(
            ChatMessage(
              text: "Gagal: $errMsg",
              isUser: false,
              time: DateTime.now(),
            ),
          );
          _isLoading = false;
        });
      }
    } catch (e) {
      _history.removeLast();
      setState(() {
        _messages.add(
          ChatMessage(
            text:
                "Tidak dapat terhubung ke server. Periksa koneksi internet kamu.",
            isUser: false,
            time: DateTime.now(),
          ),
        );
        _isLoading = false;
      });
    }
    _scrollToBottom();
  }

  String _formatTime(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  void _confirmClear() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ChatColors.bgPanel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: ChatColors.border),
        ),
        title: const Text(
          "Hapus percakapan?",
          style: TextStyle(color: ChatColors.textPrimary, fontSize: 17),
        ),
        content: const Text(
          "Semua pesan di sesi ini akan dihapus dan tidak bisa dikembalikan.",
          style: TextStyle(color: ChatColors.textSecondary, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              "Batal",
              style: TextStyle(color: ChatColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _messages.clear();
                _history.clear();
                _messages.add(
                  ChatMessage(
                    text: _greeting,
                    isUser: false,
                    time: DateTime.now(),
                  ),
                );
              });
            },
            child: const Text("Hapus"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ChatColors.bgDeep,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                itemCount: _messages.length + (_isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_isLoading && index == _messages.length) {
                    return _buildLoadingBubble();
                  }
                  return _buildMessageBubble(_messages[index]);
                },
              ),
            ),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  HEADER — sekarang dengan gradient tipis + blob cahaya dekoratif
  //  supaya senada dengan tema "dark blue variatif" di halaman lain,
  //  tidak lagi warna panel solid yang flat.
  // ═══════════════════════════════════════════════════════════════
  Widget _buildHeader() {
    return ClipRect(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [ChatColors.bgPanel, Color(0xFF171C36), Color(0xFF15193E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: const Border(bottom: BorderSide(color: ChatColors.border)),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Blob cahaya lembut di kanan atas, sekadar aksen depth.
            Positioned(
              top: -50,
              right: -30,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      ChatColors.accentViolet.withValues(alpha: 0.22),
                      ChatColors.accentViolet.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              children: [
                // ── Ikon terminal (tetap di kiri) ───────────────────
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [ChatColors.accentBlue, ChatColors.accentViolet],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: [
                      BoxShadow(
                        color: ChatColors.accentBlue.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.terminal_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                // ── Judul + status ──────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Asisten Coding",
                        style: TextStyle(
                          color: ChatColors.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: ChatColors.accentMint,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            "Online · Gemini",
                            style: TextStyle(
                              color: ChatColors.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // ── Tombol hapus percakapan ─────────────────────────
                IconButton(
                  icon: const Icon(
                    Icons.delete_sweep_rounded,
                    color: ChatColors.textSecondary,
                    size: 21,
                  ),
                  tooltip: "Hapus percakapan",
                  onPressed: _confirmClear,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  BUBBLE PESAN
  //  Bubble AI sekarang punya background + border panel yang jelas
  //  (konsisten dengan gaya bubble loading), tidak lagi transparan
  //  menyatu dengan latar chat.
  // ═══════════════════════════════════════════════════════════════
  Widget _buildMessageBubble(ChatMessage msg) {
    final isUser = msg.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) _buildAvatar(),
          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.78,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: isUser ? 16 : 14,
                    vertical: isUser ? 11 : 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: isUser
                        ? const LinearGradient(
                            colors: [ChatColors.accentBlue, Color(0xFF4A7BFF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: isUser ? null : ChatColors.bgPanel,
                    border: isUser
                        ? null
                        : Border.all(color: ChatColors.border),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 2),
                      bottomRight: Radius.circular(isUser ? 2 : 16),
                    ),
                  ),
                  child: isUser
                      ? Text(
                          msg.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            height: 1.4,
                          ),
                        )
                      : _RichAiMessage(text: msg.text),
                ),
                const SizedBox(height: 5),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: isUser ? 4 : 4),
                  child: Text(
                    _formatTime(msg.time),
                    style: const TextStyle(
                      color: ChatColors.textSecondary,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 28,
      height: 28,
      margin: const EdgeInsets.only(right: 8, bottom: 2),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [ChatColors.accentBlue, ChatColors.accentViolet],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      child: const Icon(Icons.terminal_rounded, color: Colors.white, size: 15),
    );
  }

  Widget _buildLoadingBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          _buildAvatar(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: ChatColors.bgPanel,
              border: Border.all(color: ChatColors.border),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomRight: Radius.circular(16),
                bottomLeft: Radius.circular(2),
              ),
            ),
            child: const _TypingIndicator(),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  INPUT BAR
  //  Tombol kirim sekarang punya glow lembut saat aktif, dan border
  //  input field ikut menyorot warna aksen saat sedang difokuskan.
  // ═══════════════════════════════════════════════════════════════
  Widget _buildInputBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        14,
        10,
        14,
        10 + MediaQuery.of(context).padding.bottom * 0,
      ),
      decoration: const BoxDecoration(
        color: ChatColors.bgPanel,
        border: Border(top: BorderSide(color: ChatColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: AnimatedBuilder(
                animation: _focusNode,
                builder: (context, child) {
                  final bool focused = _focusNode.hasFocus;
                  return Container(
                    constraints: const BoxConstraints(maxHeight: 120),
                    decoration: BoxDecoration(
                      color: ChatColors.bgInput,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: focused
                            ? ChatColors.accentBlue.withValues(alpha: 0.6)
                            : ChatColors.border,
                      ),
                    ),
                    child: child,
                  );
                },
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  maxLines: null,
                  style: const TextStyle(
                    color: ChatColors.textPrimary,
                    fontSize: 14.5,
                  ),
                  cursorColor: ChatColors.accentBlue,
                  decoration: const InputDecoration(
                    hintText: "Tanyakan tentang kode...",
                    hintStyle: TextStyle(
                      color: ChatColors.textSecondary,
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _sendMessage,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: (_hasText && !_isLoading)
                      ? const LinearGradient(
                          colors: [
                            ChatColors.accentBlue,
                            ChatColors.accentViolet,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: (_hasText && !_isLoading) ? null : ChatColors.bgInput,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: (_hasText && !_isLoading)
                        ? Colors.transparent
                        : ChatColors.border,
                  ),
                  boxShadow: (_hasText && !_isLoading)
                      ? [
                          BoxShadow(
                            color: ChatColors.accentBlue.withValues(alpha: 0.4),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  Icons.arrow_upward_rounded,
                  color: (_hasText && !_isLoading)
                      ? Colors.white
                      : ChatColors.textSecondary,
                  size: 21,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  RENDER PESAN AI — markdown + code block bergaya editor
// ═══════════════════════════════════════════════════════════════
class _RichAiMessage extends StatelessWidget {
  final String text;

  const _RichAiMessage({required this.text});

  List<_MsgSegment> _parseSegments(String input) {
    final segments = <_MsgSegment>[];
    final pattern = RegExp(r'```(\w*)\n?([\s\S]*?)```');
    int lastEnd = 0;

    for (final match in pattern.allMatches(input)) {
      if (match.start > lastEnd) {
        final plain = input.substring(lastEnd, match.start).trim();
        if (plain.isNotEmpty) segments.add(_MsgSegment.text(plain));
      }
      final lang = match.group(1) ?? '';
      final code = match.group(2)?.trimRight() ?? '';
      segments.add(_MsgSegment.code(code, lang));
      lastEnd = match.end;
    }

    if (lastEnd < input.length) {
      final plain = input.substring(lastEnd).trim();
      if (plain.isNotEmpty) segments.add(_MsgSegment.text(plain));
    }

    if (segments.isEmpty) segments.add(_MsgSegment.text(input));
    return segments;
  }

  @override
  Widget build(BuildContext context) {
    final segments = _parseSegments(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: segments.map((seg) {
        if (seg.isCode) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: _CodeBlock(code: seg.content, language: seg.language),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: MarkdownBody(
            data: seg.content,
            selectable: true,
            styleSheet: MarkdownStyleSheet(
              p: const TextStyle(
                color: ChatColors.textPrimary,
                fontSize: 14.5,
                height: 1.45,
              ),
              strong: const TextStyle(
                color: ChatColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              em: const TextStyle(
                color: ChatColors.textPrimary,
                fontStyle: FontStyle.italic,
              ),
              code: const TextStyle(
                color: ChatColors.accentMint,
                backgroundColor: ChatColors.codeBg,
                fontSize: 13,
                fontFamily: 'monospace',
              ),
              listBullet: const TextStyle(
                color: ChatColors.textPrimary,
                fontSize: 14.5,
              ),
              h1: const TextStyle(
                color: ChatColors.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
              h2: const TextStyle(
                color: ChatColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
              h3: const TextStyle(
                color: ChatColors.textPrimary,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _MsgSegment {
  final String content;
  final bool isCode;
  final String language;

  _MsgSegment.text(this.content) : isCode = false, language = '';
  _MsgSegment.code(this.content, this.language) : isCode = true;
}

// ── Code block bergaya jendela editor ──────────
class _CodeBlock extends StatefulWidget {
  final String code;
  final String language;

  const _CodeBlock({required this.code, required this.language});

  @override
  State<_CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState extends State<_CodeBlock> {
  bool _copied = false;

  void _copyCode() {
    Clipboard.setData(ClipboardData(text: widget.code));
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: ChatColors.codeBg,
          border: Border.all(color: ChatColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: const BoxDecoration(
                color: Color(0xFF11141F),
                border: Border(bottom: BorderSide(color: ChatColors.border)),
              ),
              child: Row(
                children: [
                  _dot(const Color(0xFFFF5F57)),
                  const SizedBox(width: 5),
                  _dot(const Color(0xFFFEBC2E)),
                  const SizedBox(width: 5),
                  _dot(const Color(0xFF28C840)),
                  const SizedBox(width: 10),
                  Text(
                    widget.language.isNotEmpty ? widget.language : 'code',
                    style: const TextStyle(
                      color: ChatColors.textSecondary,
                      fontSize: 11.5,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _copyCode,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _copied ? Icons.check_rounded : Icons.copy_rounded,
                          size: 13,
                          color: _copied
                              ? ChatColors.accentMint
                              : ChatColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _copied ? 'Disalin' : 'Salin',
                          style: TextStyle(
                            color: _copied
                                ? ChatColors.accentMint
                                : ChatColors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  widget.code,
                  style: const TextStyle(
                    color: ChatColors.textPrimary,
                    fontSize: 13,
                    fontFamily: 'monospace',
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// ── Animasi typing ─────────────────────────────────────────────────
class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      3,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 400),
      ),
    );
    _animations = _controllers
        .map(
          (c) => Tween<double>(
            begin: 0,
            end: -6,
          ).animate(CurvedAnimation(parent: c, curve: Curves.easeInOut)),
        )
        .toList();
    for (int i = 0; i < _controllers.length; i++) {
      Future.delayed(Duration(milliseconds: i * 150), () {
        if (mounted) _controllers[i].repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        3,
        (i) => AnimatedBuilder(
          animation: _animations[i],
          builder: (_, _) => Transform.translate(
            offset: Offset(0, _animations[i].value),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: ChatColors.accentBlue,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
