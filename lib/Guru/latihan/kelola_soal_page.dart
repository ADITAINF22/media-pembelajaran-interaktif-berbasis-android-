import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class KelolaSoalPage extends StatelessWidget {
  final String idLatihan;
  final String judulLatihan;

  const KelolaSoalPage({
    super.key,
    required this.idLatihan,
    required this.judulLatihan,
  });

  void _showFormSoal(
    BuildContext context, {
    String? idSoal,
    String? pertanyaanAwal,
    List<String>? pilihanAwal,
    int jawabanBenarAwal = 0,
    int bobotAwal = 10,
  }) {
    final formKey = GlobalKey<FormState>();
    final pertanyaanController = TextEditingController(
      text: pertanyaanAwal ?? '',
    );
    final bobotController = TextEditingController(text: bobotAwal.toString());
    final pilihanList = pilihanAwal ?? ['', '', '', ''];
    final pilihanControllers = pilihanList
        .map((p) => TextEditingController(text: p))
        .toList();
    int jawabanBenar = jawabanBenarAwal;
    final labelHuruf = ['A', 'B', 'C', 'D'];
    final isEdit = idSoal != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isEdit ? "Edit Soal" : "Tambah Soal",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: pertanyaanController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: "Pertanyaan",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? "Wajib diisi"
                          : null,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Pilihan Jawaban (pilih radio untuk jawaban benar)",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    RadioGroup<int>(
                      groupValue: jawabanBenar,
                      onChanged: (value) =>
                          setModalState(() => jawabanBenar = value!),
                      child: Column(
                        children: List.generate(4, (i) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Radio<int>(
                                  value: i,
                                  activeColor: const Color(0xFF4B6EFF),
                                ),
                                Expanded(
                                  child: TextFormField(
                                    controller: pilihanControllers[i],
                                    decoration: InputDecoration(
                                      labelText: "Pilihan ${labelHuruf[i]}",
                                      border: const OutlineInputBorder(),
                                    ),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                        ? "Wajib diisi"
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                    TextFormField(
                      controller: bobotController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Bobot Nilai",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? "Wajib diisi"
                          : null,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4B6EFF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final data = {
                          'id_latihan': idLatihan,
                          'pertanyaan': pertanyaanController.text.trim(),
                          'pilihan_jawaban': pilihanControllers
                              .map((c) => c.text.trim())
                              .toList(),
                          'jawaban_benar': jawabanBenar,
                          'bobot_nilai':
                              int.tryParse(bobotController.text.trim()) ?? 10,
                        };
                        if (isEdit) {
                          await FirebaseFirestore.instance
                              .collection('soal_latihan')
                              .doc(idSoal)
                              .update(data);
                        } else {
                          await FirebaseFirestore.instance
                              .collection('soal_latihan')
                              .add(data);
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text("Simpan Soal"),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF4F6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF4B6EFF),
        foregroundColor: Colors.white,
        title: Text("Soal: $judulLatihan"),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF4B6EFF),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Tambah Soal", style: TextStyle(color: Colors.white)),
        onPressed: () => _showFormSoal(context),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('soal_latihan')
            .where('id_latihan', isEqualTo: idLatihan)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text("Belum ada soal. Tambahkan soal baru."),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final idSoal = doc.id;
              final pertanyaan = data['pertanyaan'] ?? '-';
              final pilihan = List<String>.from(data['pilihan_jawaban'] ?? []);
              final jawabanBenar = data['jawaban_benar'] ?? 0;
              final bobot = data['bobot_nilai'] ?? 0;

              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: const Color(0xFF4B6EFF),
                            child: Text(
                              "${index + 1}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              pertanyaan,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...List.generate(pilihan.length, (i) {
                        final benar = i == jawabanBenar;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4, left: 36),
                          child: Row(
                            children: [
                              Icon(
                                benar
                                    ? Icons.check_circle
                                    : Icons.circle_outlined,
                                size: 16,
                                color: benar ? Colors.green : Colors.grey,
                              ),
                              const SizedBox(width: 6),
                              Text(pilihan[i]),
                            ],
                          ),
                        );
                      }),
                      Padding(
                        padding: const EdgeInsets.only(left: 36, top: 4),
                        child: Text(
                          "Bobot nilai: $bobot",
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.edit,
                                color: Color(0xFF4B6EFF),
                              ),
                              onPressed: () => _showFormSoal(
                                context,
                                idSoal: idSoal,
                                pertanyaanAwal: pertanyaan,
                                pilihanAwal: pilihan,
                                jawabanBenarAwal: jawabanBenar,
                                bobotAwal: bobot,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => FirebaseFirestore.instance
                                  .collection('soal_latihan')
                                  .doc(idSoal)
                                  .delete(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
