// lib/screens/planning_screen.dart (VERSION FINALE AVEC PROGRESSION SÉQUENTIELLE ET UX AMÉLIORÉE)

import 'dart:async';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:revision_planner/models/revision_item.dart';
import 'package:revision_planner/services/planner_manager.dart';
import 'package:revision_planner/models/daily_schedule.dart';
import 'package:revision_planner/widgets/app_logo.dart';

class PlanningScreen extends StatefulWidget {
  final RevisionItem item;

  const PlanningScreen({required this.item, super.key});

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  // Désactiver complètement les boutons pendant les mises à jour
  bool _isProcessing = false;

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  // Fonction pour formater les heures décimales en Hh Mmin (ex: 1 h 30 min)
  String _formatDuration(double durationHours) {
    final int minutes = (durationHours * 60).round();

    if (minutes == 0) {
      return 'moins d\'une minute';
    } else if (minutes < 60) {
      return '$minutes minutes';
    } else {
      final h = minutes ~/ 60;
      final m = minutes % 60;

      if (m == 0) {
        return '$h heure(s)';
      } else {
        return '$h h $m min';
      }
    }
  }

  // NOUVELLE MÉTHODE : Utilisation de la méthode transactionnelle du manager avec protection renforcée
  Future<void> updateProgress(PlannerManager manager, String itemId, int increment) async {
    // Protection immédiate : si une opération est en cours, ignorer complètement
    if (_isProcessing) {
      return;
    }
    
    // Désactiver immédiatement tous les boutons AVANT toute autre opération
    _isProcessing = true;
    if (mounted) {
      setState(() {});
    }
    
    // Attendre un court délai pour s'assurer que setState est appliqué
    await Future.delayed(const Duration(milliseconds: 50));
    
    try {
      // Double vérification après le délai
      if (_isProcessing) {
        // Utiliser la nouvelle méthode transactionnelle du manager
        final success = manager.incrementCompletedChapters(itemId, increment);
        
        if (!success) {
          // L'opération a été ignorée (probablement déjà en cours ou valeur invalide)
          return;
        }
        
        // Attendre un délai pour s'assurer que la mise à jour est complète
        await Future.delayed(const Duration(milliseconds: 500));
      }
      
    } finally {
      // Réactiver les boutons après un délai supplémentaire pour éviter les doubles clics
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        _isProcessing = false;
        setState(() {});
      }
    }
  }

  // Fonction pour afficher le dialogue de marquage multiple
  Future<void> _showMarkMultipleDialog(
    BuildContext context,
    PlannerManager manager,
    RevisionItem currentItem,
  ) async {
    final TextEditingController controller = TextEditingController();
    final maxChapters = currentItem.chaptersCount - currentItem.completedChapters;

    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Marquer plusieurs chapitres'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Combien de chapitres voulez-vous marquer comme complétés ?'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Nombre de chapitres (max: $maxChapters)',
                border: const OutlineInputBorder(),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = int.tryParse(controller.text);
              if (value != null && value > 0 && value <= maxChapters) {
                Navigator.of(context).pop(value);
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Veuillez entrer un nombre entre 1 et $maxChapters'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (result != null && result > 0 && mounted) {
      await updateProgress(manager, currentItem.id, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Utilisation de Consumer pour écouter les changements sur le manager
    return Consumer<PlannerManager>(
      builder: (context, manager, child) {

        // 1. Récupération sécurisée de la version la plus récente de l'item
        final currentItemIndex = manager.revisionItems.indexWhere((i) => i.id == widget.item.id);

        if (currentItemIndex == -1) {
          // Utilisation de Future.microtask pour éviter l'erreur de build
          Future.microtask(() {
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          });
          return const Scaffold(body: Center(child: Text("Matière introuvable.")));
        }

        final currentItem = manager.revisionItems[currentItemIndex];

        // Génération du planning théorique complet pour les chapitres restants
        final List<DailySchedule> schedule = manager.generateDailySchedule(currentItem);

        final double progress = currentItem.chaptersCount > 0
            ? currentItem.completedChapters / currentItem.chaptersCount
            : 0.0;


        final primaryColor = Theme.of(context).colorScheme.primary;
        final isCompleted = progress == 1.0;

        // Temps maximal par jour (saisie utilisateur)
        final dailyTimeLimitText = _formatDuration(currentItem.totalAvailableTimeHours);

        return Scaffold(
          appBar: AppBar(
            title: Text('Planning: ${currentItem.subject}'),
          ),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Résumé et Progression
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Theme.of(context).colorScheme.primary.withOpacity(0.1),
                          Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Progression : ${currentItem.completedChapters}/${currentItem.chaptersCount} (${(progress * 100).toInt()}%)',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 10,
                            backgroundColor: Colors.grey[300],
                            color: isCompleted ? Colors.green : primaryColor,
                          ),
                        ),

                        // Boutons d'interaction rapide (UX AMÉLIORÉE)
                        // Utilisation de GestureDetector pour éviter les doubles clics
                        Wrap(
                          alignment: WrapAlignment.spaceAround,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            // Bouton Annuler l'achèvement avec zone de clic précise
                            GestureDetector(
                              onTap: (!_isProcessing && currentItem.completedChapters > 0) 
                                  ? () {
                                      if (!_isProcessing) {
                                        updateProgress(manager, currentItem.id, -1);
                                      }
                                    }
                                  : null,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: (!_isProcessing && currentItem.completedChapters > 0) 
                                      ? Colors.redAccent.withOpacity(0.1)
                                      : Colors.grey.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: (!_isProcessing && currentItem.completedChapters > 0) 
                                        ? Colors.redAccent 
                                        : Colors.grey,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.undo, 
                                      size: 18,
                                      color: (!_isProcessing && currentItem.completedChapters > 0) 
                                          ? Colors.redAccent 
                                          : Colors.grey
                                    ),
                                    const SizedBox(width: 8),
                                    _isProcessing
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Text('Annuler 1', style: TextStyle(fontSize: 14)),
                                  ],
                                ),
                              ),
                            ),
                            // Bouton Marquer comme fait avec zone de clic précise
                            GestureDetector(
                              onTap: (!_isProcessing && currentItem.completedChapters < currentItem.chaptersCount) 
                                  ? () {
                                      if (!_isProcessing) {
                                        updateProgress(manager, currentItem.id, 1);
                                      }
                                    }
                                  : null,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: (!_isProcessing && currentItem.completedChapters < currentItem.chaptersCount) 
                                      ? Colors.green.withOpacity(0.1)
                                      : Colors.grey.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: (!_isProcessing && currentItem.completedChapters < currentItem.chaptersCount) 
                                        ? Colors.green 
                                        : Colors.grey,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline, 
                                      size: 18,
                                      color: (!_isProcessing && currentItem.completedChapters < currentItem.chaptersCount) 
                                          ? Colors.green 
                                          : Colors.grey
                                    ),
                                    const SizedBox(width: 8),
                                    _isProcessing
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Text('Marquer 1', style: TextStyle(fontSize: 14)),
                                  ],
                                ),
                              ),
                            ),
                            // Bouton Marquer plusieurs
                            GestureDetector(
                              onTap: (!_isProcessing && currentItem.completedChapters < currentItem.chaptersCount) 
                                  ? () {
                                      if (!_isProcessing) {
                                        _showMarkMultipleDialog(context, manager, currentItem);
                                      }
                                    }
                                  : null,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: (!_isProcessing && currentItem.completedChapters < currentItem.chaptersCount) 
                                      ? Colors.blue.withOpacity(0.1)
                                      : Colors.grey.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: (!_isProcessing && currentItem.completedChapters < currentItem.chaptersCount) 
                                        ? Colors.blue 
                                        : Colors.grey,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.checklist, 
                                      size: 18,
                                      color: (!_isProcessing && currentItem.completedChapters < currentItem.chaptersCount) 
                                          ? Colors.blue 
                                          : Colors.grey
                                    ),
                                    const SizedBox(width: 8),
                                    const Text('Marquer plusieurs', style: TextStyle(fontSize: 14)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                    ),
                ),

                const SizedBox(height: 16),
                const Text(
                  'Répartition quotidienne (Chapitres restants) :',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),

                // Liste du planning généré (LOGIQUE SÉQUENTIELLE DE CONSOMMATION)
                Expanded(
                  child: schedule.isEmpty && currentItem.completedChapters < currentItem.chaptersCount
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "🚨 PLANIFICATION IMPOSSIBLE 🚨",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "La date limite est trop proche pour la charge de travail restante, compte tenu de votre limite de temps quotidienne de $dailyTimeLimitText (et l'estimation de 45 minutes par chapitre).",
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Solution : Allongez la date limite ou augmentez votre temps disponible par jour.",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, color: primaryColor, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  )
                      : schedule.isEmpty && currentItem.completedChapters == currentItem.chaptersCount
                      ? const Center(child: Text("Félicitations, cette matière est complétée !"))
                      : Builder(
                    builder: (context) {

                      // Logique pour consommer séquentiellement les chapitres déjà faits
                      final List<DailySchedule> displayedSchedule = [];
                      int completedChaptersCounter = currentItem.completedChapters;

                      // Constante de temps par chapitre (0.75 heures)
                      const double assumedTimePerChapterHours = 0.75;

                      for (final day in schedule) {
                        int chaptersToDisplay = day.chaptersToReview.toInt();
                        double durationToDisplay = day.estimatedDurationHours;

                        if (completedChaptersCounter > 0) {
                          if (completedChaptersCounter >= chaptersToDisplay) {
                            // Jour entièrement consommé
                            completedChaptersCounter -= chaptersToDisplay;
                            continue;
                          } else {
                            // Jour partiellement consommé
                            chaptersToDisplay -= completedChaptersCounter;
                            durationToDisplay = chaptersToDisplay * assumedTimePerChapterHours;
                            completedChaptersCounter = 0;
                          }
                        }

                        // Si le jour a encore des chapitres à faire, l'ajouter à l'affichage
                        if (chaptersToDisplay > 0) {
                          displayedSchedule.add(
                              DailySchedule(
                                date: day.date,
                                chaptersToReview: chaptersToDisplay.toDouble(),
                                estimatedDurationHours: durationToDisplay,
                              )
                          );
                        }
                      }

                      // Afficher la liste filtrée (displayedSchedule) avec SWIPE-TO-MARK
                      return ListView.builder(
                        itemCount: displayedSchedule.length,
                        itemBuilder: (ctx, index) {
                          final day = displayedSchedule[index];
                          final chapters = day.chaptersToReview.toInt();
                          final String timeText = _formatDuration(day.estimatedDurationHours);

                          // Widget pour le fond vert lors du swipe - créé de manière stable
                          final swipeBackground = Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Icon(Icons.check_circle, color: Colors.white, size: 30),
                                SizedBox(width: 12),
                                Text(
                                  'Marquer comme terminé',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          );

                          // Créer une clé unique et stable basée sur l'ID de l'item et l'index
                          final uniqueKey = ValueKey('${currentItem.id}_day_${day.date.millisecondsSinceEpoch}_$index');

                          return Dismissible(
                            key: uniqueKey,
                            direction: DismissDirection.endToStart,
                            background: swipeBackground,
                            confirmDismiss: (direction) async {
                              // Vérifier si on peut marquer un chapitre
                              if (_isProcessing || currentItem.completedChapters >= currentItem.chaptersCount) {
                                return false;
                              }
                              
                              // Marquer UN SEUL chapitre comme terminé lors du swipe
                              if (!_isProcessing && currentItem.completedChapters < currentItem.chaptersCount) {
                                updateProgress(manager, currentItem.id, 1);
                              }
                              
                              // Retourner false pour empêcher le dismiss réel
                              // car on ne veut pas supprimer l'item de la liste
                              return false;
                            },
                            child: Card(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: primaryColor,
                                  child: Text('${index + 1}', style: const TextStyle(color: Colors.white)),
                                ),
                                title: Text(
                                  _formatDate(day.date),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                // SUBTITLE AVEC ICÔNES EXPLICITES (UX AMÉLIORÉE)
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      // Icône Chapitre
                                      const Icon(Icons.menu_book, size: 16, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          '$chapters Chapitre(s) à réviser',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),

                                      const SizedBox(width: 12),

                                      // Icône Temps
                                      const Icon(Icons.timer, size: 16, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          '~$timeText',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                trailing: Icon(
                                  Icons.swipe_left,
                                  color: Colors.grey[400],
                                  size: 20,
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}