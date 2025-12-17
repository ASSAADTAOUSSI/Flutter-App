// lib/models/revision_item.dart (Code Corrigé)

import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

// Génération de l'adaptateur : flutter pub run build_runner build
part 'revision_item.g.dart';

@HiveType(typeId: 0)
class RevisionItem extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String subject;

  @HiveField(2)
  final double totalAvailableTimeHours;

  @HiveField(3)
  final int chaptersCount;

  @HiveField(4)
  final DateTime deadline;

  @HiveField(5)
  final int completedChapters;

  // NOUVEAU CHAMP : Date de création pour le calcul de l'avancement (Statut En Retard/En Avance)
  @HiveField(6)
  final DateTime createdAt;

  RevisionItem({
    required this.id,
    required this.subject,
    required this.chaptersCount,
    required this.totalAvailableTimeHours,
    required this.deadline,
    this.completedChapters = 0,
    required this.createdAt, // AJOUT AU CONSTRUCTEUR
  });

  // Utilitaire pour générer un ID unique
  static String generateId() {
    return const Uuid().v4();
  }

  // Méthode copyWith pour l'édition et les mises à jour
  RevisionItem copyWith({
    String? subject,
    int? chaptersCount,
    double? totalAvailableTimeHours,
    DateTime? deadline,
    int? completedChapters,
    DateTime? createdAt, // AJOUT AU copyWith
  }) {
    return RevisionItem(
      id: id,
      subject: subject ?? this.subject,
      chaptersCount: chaptersCount ?? this.chaptersCount,
      totalAvailableTimeHours: totalAvailableTimeHours ?? this.totalAvailableTimeHours,
      deadline: deadline ?? this.deadline,
      completedChapters: completedChapters ?? this.completedChapters,
      createdAt: createdAt ?? this.createdAt, // UTILISATION DANS copyWith
    );
  }
}