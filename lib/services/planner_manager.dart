// lib/services/planner_manager.dart (VERSION FINALE - LOGIQUE DE FAISABILITÉ 45 MIN/CHAPITRE)

import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:revision_planner/models/revision_item.dart';
import 'package:revision_planner/models/daily_schedule.dart';
import 'package:revision_planner/services/api_service.dart';

class PlannerManager extends ChangeNotifier {

  final ApiService _apiService = ApiService();

  String _apiStatus = "Non testé";
  String get apiStatus => _apiStatus;

  final Box<RevisionItem> _revisionBox = Hive.box<RevisionItem>('revisionBox');
  final List<RevisionItem> _revisionItems = [];

  PlannerManager() {
    _loadItemsFromHive();
    _testApiConnection();
  }

  // Fonction de test API
  Future<void> _testApiConnection() async {
    _apiStatus = "Connexion en cours...";
    notifyListeners();

    try {
      final data = await _apiService.fetchSampleApiData();
      _apiStatus = "API OK (Reçu ${data.length} entrées)";
    } catch (e) {
      _apiStatus = "API ERREUR: ${e.toString().replaceAll('Exception: ', '')}";
    }
    notifyListeners();
  }

  // Fonctions de Persistance
  void _loadItemsFromHive() {
    _revisionItems.addAll(_revisionBox.values);
  }

  void _saveItemsToHive() {
    _revisionBox.clear();
    _revisionBox.addAll(_revisionItems);
  }

  // Getters
  List<RevisionItem> get revisionItems => _revisionItems;
  List<RevisionItem> get activeRevisionItems {
    return _revisionItems.where((item) => item.completedChapters < item.chaptersCount).toList();
  }
  List<RevisionItem> get completedRevisionItems {
    return _revisionItems.where((item) => item.completedChapters >= item.chaptersCount).toList();
  }

  // =======================================================
  // Logique CRUD
  // =======================================================

  void addRevisionItem({
    required String subject,
    required int chaptersCount,
    required double totalAvailableTimeHours, // Ceci est la LIMITE QUOTIDIENNE
    required DateTime deadline,
  }) {
    final newItem = RevisionItem(
      id: RevisionItem.generateId(),
      subject: subject,
      chaptersCount: chaptersCount,
      totalAvailableTimeHours: totalAvailableTimeHours,
      deadline: deadline,
      completedChapters: 0,
      createdAt: DateTime.now(), // <-- AJOUT ET INITIALISATION DU CHAMP createdAt
    );
    _revisionItems.add(newItem);
    _saveItemsToHive();
    notifyListeners();
  }

  void updateRevisionItem(RevisionItem updatedItem) {
    final index = _revisionItems.indexWhere((item) => item.id == updatedItem.id);

    if (index >= 0) {
      _revisionItems[index] = updatedItem;
      _saveItemsToHive();
      notifyListeners();
    }
  }

  void deleteRevisionItem(String itemId) {
    _revisionItems.removeWhere((item) => item.id == itemId);
    _saveItemsToHive();
    notifyListeners();
  }

  // Verrouillage pour éviter les mises à jour simultanées
  final Set<String> _updatingItemIds = {};

  void updateCompletedChapters(String itemId, int newCompletedCount) {
    final index = _revisionItems.indexWhere((item) => item.id == itemId);

    if (index >= 0) {
      final oldItem = _revisionItems[index];
      final updatedCompletedCount = newCompletedCount.clamp(0, oldItem.chaptersCount);

      // Le champ createdAt n'est pas modifié ici
      final updatedItem = oldItem.copyWith(
        completedChapters: updatedCompletedCount,
      );

      _revisionItems[index] = updatedItem;
      _saveItemsToHive();
      notifyListeners();
    }
  }

  // NOUVELLE MÉTHODE : Mise à jour transactionnelle avec vérification
  // Cette méthode garantit qu'une seule mise à jour peut se produire à la fois pour un item
  bool incrementCompletedChapters(String itemId, int increment) {
    // Vérifier si une opération est déjà en cours pour cet item
    if (_updatingItemIds.contains(itemId)) {
      return false; // Opération déjà en cours, ignorer
    }

    final index = _revisionItems.indexWhere((item) => item.id == itemId);
    if (index < 0) {
      return false; // Item introuvable
    }

    // Marquer comme en cours de mise à jour
    _updatingItemIds.add(itemId);

    try {
      final currentItem = _revisionItems[index];
      final currentValue = currentItem.completedChapters;
      
      // Calculer la nouvelle valeur
      final newValue = (currentValue + increment).clamp(0, currentItem.chaptersCount);
      
      // Vérifier que la valeur a vraiment changé
      if (newValue == currentValue) {
        return false; // Pas de changement nécessaire
      }

      // Appliquer la mise à jour
      final updatedItem = currentItem.copyWith(
        completedChapters: newValue,
      );

      _revisionItems[index] = updatedItem;
      _saveItemsToHive();
      
      // Notifier les listeners APRÈS la mise à jour
      notifyListeners();
      
      return true; // Succès
    } finally {
      // Retirer le verrou après un court délai pour éviter les reconstructions rapides
      Future.delayed(const Duration(milliseconds: 300), () {
        _updatingItemIds.remove(itemId);
      });
    }
  }

  // =======================================================
  // Logique de planification (Schedule)
  // =======================================================

  List<DailySchedule> generateDailySchedule(RevisionItem item) {
    final now = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

    // La planification doit se terminer la veille de la deadline
    final finalRevisionDate = item.deadline.subtract(const Duration(days: 1));
    final deadline = DateTime(finalRevisionDate.year, finalRevisionDate.month, finalRevisionDate.day);

    if (deadline.isBefore(now)) return [];

    final chaptersRemaining = item.chaptersCount - item.completedChapters;

    // La valeur entrée par l'utilisateur est la LIMITE QUOTIDIENNE (en heures)
    final double dailyTimeLimitHours = item.totalAvailableTimeHours;

    if (chaptersRemaining <= 0 || dailyTimeLimitHours <= 0) return [];

    final availableDays = deadline.difference(now).inDays + 1;
    if (availableDays <= 0) return [];

    // =========================================================
    // NOUVELLE LOGIQUE : TEMPS PAR CHAPITRE FIXÉ (45 minutes = 0.75 heures)
    // =========================================================
    // Ceci est la base de notre étude de faisabilité
    const double _assumedTimePerChapterHours = 0.75;

    // 1. Répartition des chapitres sur le nombre de jours disponibles (logique équitable)
    final int chaptersBasePerDay = chaptersRemaining ~/ availableDays;
    final int chaptersSurplusDays = chaptersRemaining % availableDays;

    final List<DailySchedule> schedule = [];
    int chaptersAssigned = 0;

    // Détecteur de planning impossible
    bool planningIsImpossible = false;

    for (int i = 0; i < availableDays; i++) {
      final date = now.add(Duration(days: i));
      int chaptersToday = chaptersBasePerDay;

      if (i < chaptersSurplusDays) {
        chaptersToday += 1;
      }

      chaptersToday = chaptersToday.clamp(0, chaptersRemaining - chaptersAssigned);

      if (chaptersToday > 0) {

        // Calcul du temps RÉELLEMENT NÉCESSAIRE pour cette charge quotidienne (basé sur 45 min/chapitre)
        final double requiredDurationHours = chaptersToday * _assumedTimePerChapterHours;

        // 2. ÉTUDE DE FAISABILITÉ : Vérifier si le temps requis dépasse la limite quotidienne
        // On utilise 0.01 de marge pour les erreurs de virgule flottante
        if (requiredDurationHours > dailyTimeLimitHours + 0.01) {
          planningIsImpossible = true;
          break; // Le plan échoue dès qu'un jour dépasse la limite
        }

        schedule.add(
          DailySchedule(
            date: date,
            chaptersToReview: chaptersToday.toDouble(),
            // Le temps estimé est le temps RÉELLEMENT REQUIS par la charge
            estimatedDurationHours: requiredDurationHours,
          ),
        );
        chaptersAssigned += chaptersToday;
      } else if (chaptersAssigned >= chaptersRemaining) {
        break;
      }
    }

    // Si le plan est impossible ou si des chapitres n'ont pas pu être assignés
    if (planningIsImpossible || chaptersAssigned < chaptersRemaining) {
      return [];
    }

    return schedule;
  }
}