import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/database_service.dart';
import '../models/flashcard.dart';

class ManageFlashcardsScreen extends StatefulWidget {
  final String materialId;
  final String materialTitle;

  const ManageFlashcardsScreen({
    super.key,
    required this.materialId,
    required this.materialTitle,
  });

  @override
  State<ManageFlashcardsScreen> createState() => _ManageFlashcardsScreenState();
}

class _ManageFlashcardsScreenState extends State<ManageFlashcardsScreen> {
  Future<void> _showFlashcardDialog([Flashcard? flashcard]) async {
    final mandarinController = TextEditingController(
      text: flashcard?.mandarinText ?? '',
    );
    final pinyinController = TextEditingController(
      text: flashcard?.pinyin ?? '',
    );
    final indoController = TextEditingController(
      text: flashcard?.indonesianTranslation ?? '',
    );

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: Text(flashcard == null ? 'Tambah Kata' : 'Edit Kata'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: mandarinController,
                decoration: const InputDecoration(
                  labelText: 'Teks Mandarin',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: pinyinController,
                decoration: const InputDecoration(
                  labelText: 'Pinyin',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: indoController,
                decoration: const InputDecoration(
                  labelText: 'Terjemahan Indonesia',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final mandarin = mandarinController.text.trim();
              final pinyin = pinyinController.text.trim();
              final indo = indoController.text.trim();

              if (mandarin.isEmpty || indo.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Teks Mandarin dan terjemahan wajib diisi.'),
                  ),
                );
                return;
              }

              final db = context.read<DatabaseService>();
              if (flashcard == null) {
                await db.addFlashcard(
                  widget.materialId,
                  mandarin,
                  pinyin,
                  indo,
                );
              } else {
                flashcard.mandarinText = mandarin;
                flashcard.pinyin = pinyin;
                flashcard.indonesianTranslation = indo;
                await db.updateFlashcard(flashcard);
              }

              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    mandarinController.dispose();
    pinyinController.dispose();
    indoController.dispose();
  }

  Future<void> _confirmDelete(DatabaseService db, Flashcard flashcard) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Hapus kata?'),
        content: Text('Kata "${flashcard.mandarinText}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await db.deleteFlashcard(flashcard.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = context.watch<DatabaseService>();
    final flashcards = db.getFlashcards(widget.materialId);

    return Scaffold(
      appBar: AppBar(title: Text('Kata: ${widget.materialTitle}')),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () => _showFlashcardDialog(),
      ),
      body: flashcards.isEmpty
          ? const Center(child: Text('Belum ada kata untuk materi ini.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: flashcards.length,
              itemBuilder: (context, index) {
                final f = flashcards[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    title: Text(
                      f.mandarinText,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text('${f.pinyin}\n${f.indonesianTranslation}'),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.orange),
                          onPressed: () => _showFlashcardDialog(f),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _confirmDelete(db, f),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
