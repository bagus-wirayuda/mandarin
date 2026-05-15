import 'package:hive/hive.dart';

part 'flashcard.g.dart';

@HiveType(typeId: 1)
class Flashcard extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String materialId;

  @HiveField(2)
  String mandarinText;

  @HiveField(3)
  String pinyin;

  @HiveField(4)
  String indonesianTranslation;

  Flashcard({
    required this.id,
    required this.materialId,
    required this.mandarinText,
    required this.pinyin,
    required this.indonesianTranslation,
  });
}
