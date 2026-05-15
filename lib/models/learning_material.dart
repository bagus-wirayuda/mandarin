import 'package:hive/hive.dart';

part 'learning_material.g.dart';

@HiveType(typeId: 0)
class LearningMaterial extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  String description;

  LearningMaterial({
    required this.id,
    required this.title,
    this.description = '',
  });
}
