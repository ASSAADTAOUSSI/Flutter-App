import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:revision_planner/services/planner_manager.dart';
import 'package:revision_planner/services/auth_service.dart';
import 'package:revision_planner/screens/revision_editor_screen.dart';
import 'package:revision_planner/screens/planning_screen.dart';
import 'package:revision_planner/screens/history_screen.dart';
import 'package:revision_planner/models/revision_item.dart'; // NÉCESSAIRE pour item.createdAt
import 'package:revision_planner/widgets/app_logo.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Fonction utilitaire pour déterminer le statut d'avancement
  Map<String, dynamic> _getProgressionStatus(RevisionItem item) {
    if (item.completedChapters >= item.chaptersCount) {
      return {'text': "✅ Terminée !", 'color': Colors.green};
    }

    final now = DateTime.now();
    // Utiliser la date de création comme point de départ pour le calcul d'avancement
    final startDate = item.createdAt;
    final deadline = item.deadline;

    final daysTotal = deadline.difference(startDate).inDays.clamp(1, 999);
    final daysElapsed = now.difference(startDate).inDays.clamp(0, daysTotal);

    // --- Calcul des pourcentages ---
    final double timeProgress = daysElapsed / daysTotal;
    final double workProgress = item.chaptersCount > 0 ? item.completedChapters / item.chaptersCount : 0.0;

    // Si la progression du travail est significativement plus grande que le temps écoulé
    if (workProgress >= timeProgress * 1.1) {
      return {'text': "⬆️ En avance !", 'color': Colors.lightGreen};
    }
    // Si la progression du travail est significativement plus petite que le temps écoulé
    else if (workProgress < timeProgress * 0.9) {
      return {'text': "⬇️ En retard, attention !", 'color': Colors.red};
    } else {
      return {'text': "⏳ À temps", 'color': Colors.amber};
    }
  }

  // Fonction utilitaire pour déterminer l'urgence (pour la bordure)
  Color _getUrgencyColor(RevisionItem item) {
    if (item.completedChapters >= item.chaptersCount) {
      return Colors.green;
    }
    final daysRemaining = item.deadline.difference(DateTime.now()).inDays;

    if (daysRemaining <= 3) {
      return Colors.red; // Très Urgent
    } else if (daysRemaining <= 7) {
      return Colors.orange; // Urgent
    } else {
      return Colors.blueGrey; // Normal
    }
  }


  @override
  Widget build(BuildContext context) {

    return Consumer<PlannerManager>(
      builder: (context, manager, child) {

        final activeItems = manager.activeRevisionItems;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppLogo(size: 32, showText: false),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Mon Planning',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              // Bouton Historique
              IconButton(
                icon: const Icon(Icons.history),
                tooltip: 'Historique',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const HistoryScreen(),
                    ),
                  );
                },
              ),
              // Texte avec nombre de matières - rendu flexible pour éviter le débordement
              Flexible(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(
                      '${activeItems.length} matières',
                      style: const TextStyle(fontSize: 14, color: Colors.white),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              // Bouton de déconnexion
              Consumer<AuthService>(
                builder: (context, authService, child) {
                  return PopupMenuButton<String>(
                    icon: const Icon(Icons.account_circle),
                    onSelected: (value) async {
                      if (value == 'logout') {
                        // Demander confirmation avant de déconnecter
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Déconnexion'),
                            content: const Text('Êtes-vous sûr de vouloir vous déconnecter ?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(false),
                                child: const Text('Annuler'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(true),
                                child: const Text('Déconnexion'),
                              ),
                            ],
                          ),
                        );

                        if (confirmed == true) {
                          await authService.logout();
                          // La navigation sera gérée automatiquement par AuthWrapper
                        }
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'user',
                        enabled: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              authService.currentUser?.username ?? 'Utilisateur',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            if (authService.currentUser?.email != null)
                              Text(
                                authService.currentUser!.email,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      const PopupMenuItem(
                        value: 'logout',
                        child: Row(
                          children: [
                            Icon(Icons.logout, size: 20),
                            SizedBox(width: 8),
                            Text('Déconnexion'),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),

          body: activeItems.isEmpty
              ? const Center(
            child: Text(
              'Aucune matière active. Cliquez sur + pour commencer !',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          )
              : ListView.builder(
            itemCount: activeItems.length,
            itemBuilder: (ctx, index) {
              final item = activeItems[index];

              final double progress = item.chaptersCount > 0
                  ? item.completedChapters / item.chaptersCount
                  : 0.0;
              final int daysRemaining = item.deadline.difference(DateTime.now()).inDays.clamp(0, 999);

              final Map<String, dynamic> status = _getProgressionStatus(item);
              final Color urgencyColor = _getUrgencyColor(item);

              // 1. GESTION DE LA SUPPRESSION (Dismissible)
              return Dismissible(
                key: ValueKey(item.id),
                direction: DismissDirection.endToStart,
                onDismissed: (direction) {
                  manager.deleteRevisionItem(item.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${item.subject} supprimé.')),
                  );
                },
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete, color: Colors.white, size: 30),
                ),
                // 2. AFFICHAGE DÉTAILLÉ DE L'ITEM (Card / ListTile)
                child: Card(
                  margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: urgencyColor, width: 2.5), // Bordure colorée pour l'urgence
                  ),
                  elevation: 4,
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text('${(progress * 100).toInt()}%'),
                      // Utilisation de la couleur de statut pour le cercle
                      backgroundColor: status['color'],
                      foregroundColor: Colors.white,
                    ),
                    title: Text(item.subject, style: const TextStyle(fontWeight: FontWeight.bold)),

                    // Sous-titre amélioré avec le statut et les jours restants
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Affichage du statut (En avance, En retard, etc.)
                        Text(
                          status['text'],
                          style: TextStyle(
                            color: status['color'],
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),

                        const SizedBox(height: 4),

                        // Informations détaillées
                        Text(
                          'Jours restants: $daysRemaining | Chapitres: ${item.completedChapters}/${item.chaptersCount}',
                          style: const TextStyle(fontSize: 14),
                        ),

                        // Barre de progression
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: Colors.grey[300],
                            color: status['color'],
                          ),
                        ),
                      ],
                    ),
                    isThreeLine: true,

                    // 3. ACTIONS : Trois boutons distincts
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // BOUTON D'ÉDITION
                        IconButton(
                          icon: Icon(Icons.edit, color: Theme.of(context).colorScheme.primary),
                          onPressed: () {
                            // Navigation via Route Nommée
                            Navigator.of(context).pushNamed(
                              RevisionEditorScreen.routeName,
                              arguments: item.id, // ID de l'élément à modifier
                            );
                          },
                          tooltip: 'Modifier',
                        ),
                        // BOUTON DE SUPPRESSION
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Supprimer'),
                                content: Text('Êtes-vous sûr de vouloir supprimer "${item.subject}" ?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(),
                                    child: const Text('Annuler'),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      manager.deleteRevisionItem(item.id);
                                      Navigator.of(context).pop();
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('${item.subject} supprimé'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    },
                                    child: const Text(
                                      'Supprimer',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          tooltip: 'Supprimer',
                        ),
                        // BOUTON DE PLANNING/DÉTAILS
                        IconButton(
                          icon: const Icon(Icons.arrow_forward_ios, color: Colors.grey),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => PlanningScreen(item: item),
                              ),
                            );
                          },
                          tooltip: 'Voir le planning',
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // Bouton flottant pour l'ajout
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              Navigator.of(context).pushNamed(RevisionEditorScreen.routeName);
            },
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}