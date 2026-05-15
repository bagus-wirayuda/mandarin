import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/learning_material.dart';
import '../models/flashcard.dart';

class DatabaseService extends ChangeNotifier {
  static const String materialBoxName = 'materials';
  static const String flashcardBoxName = 'flashcards';
  final _uuid = const Uuid();

  Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(LearningMaterialAdapter());
    Hive.registerAdapter(FlashcardAdapter());
    await Hive.openBox<LearningMaterial>(materialBoxName);
    await Hive.openBox<Flashcard>(flashcardBoxName);

    await seedDatabase();
  }

  Future<void> seedDatabase() async {
    if (_materialBox.isNotEmpty) return; // Only seed if empty

    try {
      final String data = await rootBundle.loadString('assets/materi.txt');
      final lines = data.split('\n');

      String? currentMaterialId;

      for (var line in lines) {
        line = line.trim();
        if (line.isEmpty || line.startsWith('=')) continue;

        // Identifikasi kategori (semua huruf besar dan tidak ada = atau tanda kurung)
        if (line.toUpperCase() == line &&
            !line.contains('(') &&
            !line.contains('=')) {
          final material = LearningMaterial(
            id: _uuid.v4(),
            title: line,
            description: 'Kosakata $line',
          );
          await _materialBox.put(material.id, material);
          currentMaterialId = material.id;
        }
        // Identifikasi baris flashcard, contoh: "1. 我 (wǒ) = saya"
        else if (line.contains('=') &&
            line.contains('(') &&
            line.contains(')')) {
          if (currentMaterialId == null) continue;

          final parts = line.split('=');
          if (parts.length != 2) continue;

          final left = parts[0].trim();
          final indo = parts[1].trim();

          final dotIndex = left.indexOf('.');
          String withoutNumber = left;
          if (dotIndex != -1 && dotIndex < 5) {
            withoutNumber = left.substring(dotIndex + 1).trim();
          }

          final pinyinStart = withoutNumber.indexOf('(');
          final pinyinEnd = withoutNumber.indexOf(')');

          if (pinyinStart != -1 && pinyinEnd != -1) {
            final mandarin = withoutNumber.substring(0, pinyinStart).trim();
            final pinyin = withoutNumber
                .substring(pinyinStart + 1, pinyinEnd)
                .trim();

            final flashcard = Flashcard(
              id: _uuid.v4(),
              materialId: currentMaterialId,
              mandarinText: mandarin,
              pinyin: pinyin,
              indonesianTranslation: indo,
            );
            await _flashcardBox.put(flashcard.id, flashcard);
          }
        }
      }
      notifyListeners();
      developer.log(
        'Database seeded with materi.txt successfully',
        name: 'DatabaseService',
      );
    } catch (e) {
      developer.log(
        'Error seeding database',
        name: 'DatabaseService',
        error: e,
      );
    }
  }

  Box<LearningMaterial> get _materialBox =>
      Hive.box<LearningMaterial>(materialBoxName);
  Box<Flashcard> get _flashcardBox => Hive.box<Flashcard>(flashcardBoxName);

  // Materials
  List<LearningMaterial> getMaterials() {
    return _materialBox.values.toList();
  }

  Future<void> addMaterial(String title, String description) async {
    final material = LearningMaterial(
      id: _uuid.v4(),
      title: title,
      description: description,
    );
    await _materialBox.put(material.id, material);
    notifyListeners();
  }

  Future<void> updateMaterial(LearningMaterial material) async {
    await material.save();
    notifyListeners();
  }

  Future<void> deleteMaterial(String id) async {
    // Delete material
    await _materialBox.delete(id);
    // Delete associated flashcards
    final flashcardsToDelete = _flashcardBox.values
        .where((f) => f.materialId == id)
        .toList();
    for (var f in flashcardsToDelete) {
      await f.delete();
    }
    notifyListeners();
  }

  // Flashcards
  List<Flashcard> getFlashcards(String materialId) {
    return _flashcardBox.values
        .where((f) => f.materialId == materialId)
        .toList();
  }

  List<Flashcard> getAllFlashcards() {
    return _flashcardBox.values.toList();
  }

  Future<void> addFlashcard(
    String materialId,
    String mandarinText,
    String pinyin,
    String indonesianTranslation,
  ) async {
    final flashcard = Flashcard(
      id: _uuid.v4(),
      materialId: materialId,
      mandarinText: mandarinText,
      pinyin: pinyin,
      indonesianTranslation: indonesianTranslation,
    );
    await _flashcardBox.put(flashcard.id, flashcard);
    notifyListeners();
  }

  Future<void> updateFlashcard(Flashcard flashcard) async {
    await flashcard.save();
    notifyListeners();
  }

  Future<void> deleteFlashcard(String id) async {
    await _flashcardBox.delete(id);
    notifyListeners();
  }
}
