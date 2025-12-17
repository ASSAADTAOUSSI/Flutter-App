// lib/screens/revision_editor_screen.dart (Remplacement COMPLET du contenu du fichier)

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:revision_planner/models/revision_item.dart';
import 'package:revision_planner/services/planner_manager.dart';

class RevisionEditorScreen extends StatefulWidget {
  // Définition de la route nommée
  static const routeName = '/edit-revision';

  const RevisionEditorScreen({super.key});

  @override
  State<RevisionEditorScreen> createState() => _RevisionEditorScreenState();
}

class _RevisionEditorScreenState extends State<RevisionEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  // Initialisation par défaut pour le mode "Ajout"
  var _editedItem = RevisionItem(
    id: '',
    subject: '',
    chaptersCount: 0,
    totalAvailableTimeHours: 0.0,
    deadline: DateTime.now().add(const Duration(days: 7)),
    completedChapters: 0,
    // --- CORRECTION APPLIQUÉE ICI ---
    createdAt: DateTime.now(), // Le constructeur requiert maintenant 'createdAt'
  );
  var _isInit = true; // Pour s'assurer que didChangeDependencies ne s'exécute qu'une fois

  // Récupération de l'ID passé par la route pour le mode "Modification"
  @override
  void didChangeDependencies() {
    if (_isInit) {
      // Tente de récupérer l'ID (String) passé par arguments
      final itemId = ModalRoute.of(context)?.settings.arguments as String?;

      if (itemId != null) {
        final existingItem = Provider.of<PlannerManager>(context, listen: false)
            .revisionItems
            .firstWhere((item) => item.id == itemId);

        // Initialiser l'item édité avec les données existantes
        // existingItem contient déjà le champ 'createdAt'
        _editedItem = existingItem;
      }
      _isInit = false;
    }
    super.didChangeDependencies();
  }

  // =======================================================
  // FONCTION DE FORMATAGE DU TEMPS (Pour l'alerte de faisabilité)
  // =======================================================

  String _formatDuration(double durationHours) {
    // ... (votre fonction de formatage précédente)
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


  // =======================================================
  // LOGIQUE DE SAUVEGARDE ET VALIDATION DE FAISABILITÉ
  // =======================================================

  void _saveForm() {
    final isValid = _formKey.currentState!.validate();
    if (!isValid) {
      return;
    }
    _formKey.currentState!.save();

    final manager = Provider.of<PlannerManager>(context, listen: false);

    // --- LOGIQUE DE VALIDATION DE FAISABILITÉ ---
    final now = DateTime.now();
    final deadlineDateOnly = DateTime(
        _editedItem.deadline.year,
        _editedItem.deadline.month,
        _editedItem.deadline.day
    );

    // La planification doit se terminer la veille de la deadline
    final finalRevisionDate = deadlineDateOnly.subtract(const Duration(days: 1));
    final deadlineForPlanning = DateTime(finalRevisionDate.year, finalRevisionDate.month, finalRevisionDate.day);

    final availableDays = deadlineForPlanning.difference(DateTime(now.year, now.month, now.day)).inDays + 1;
    final chaptersRemaining = _editedItem.chaptersCount - _editedItem.completedChapters;
    final dailyTimeLimitHours = _editedItem.totalAvailableTimeHours;

    const double assumedTimePerChapterHours = 0.75; // 45 minutes

    if (chaptersRemaining > 0 && availableDays > 0) {
      final double theoreticalChaptersPerDay = chaptersRemaining / availableDays;
      final double maxRequiredDurationHours = theoreticalChaptersPerDay * assumedTimePerChapterHours;

      if (maxRequiredDurationHours > dailyTimeLimitHours + 0.01) {
        final requiredHoursText = _formatDuration(maxRequiredDurationHours);

        // Afficher l'alerte d'impossibilité
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '⚠️ IMPOSSIBLE : Pour respecter la date limite, vous avez besoin d\'allouer ${_formatDuration(maxRequiredDurationHours)} par jour. Votre limite est de ${_formatDuration(dailyTimeLimitHours)}.',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
        return; // Arrêter l'enregistrement
      }
    }

    // Si la validation passe, procéder à l'ajout/mise à jour
    // Note: L'ajout utilise le manager qui fournit createdAt: DateTime.now()
    if (_editedItem.id.isEmpty) {
      manager.addRevisionItem(
        subject: _editedItem.subject,
        chaptersCount: _editedItem.chaptersCount,
        totalAvailableTimeHours: _editedItem.totalAvailableTimeHours,
        deadline: _editedItem.deadline,
      );
    } else {
      manager.updateRevisionItem(_editedItem);
    }

    Navigator.of(context).pop();
  }

  // Sélécteur de date
  void _presentDatePicker() {
    showDatePicker(
      context: context,
      initialDate: _editedItem.deadline.isAfter(DateTime.now())
          ? _editedItem.deadline
          : DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    ).then((pickedDate) {
      if (pickedDate == null) {
        return;
      }
      setState(() {
        _editedItem = _editedItem.copyWith(deadline: pickedDate);
      });
    });
  }


  // =======================================================
  // WIDGETS DE SAISIE
  // =======================================================

  @override
  Widget build(BuildContext context) {
    // Si l'ID est vide, on est en mode "Ajout"
    final isEditing = _editedItem.id.isNotEmpty;

    // Convertir les heures décimales en heures/minutes pour l'affichage initial des champs
    final initialTotalMinutes = (_editedItem.totalAvailableTimeHours * 60).round();
    final initialHours = initialTotalMinutes ~/ 60;
    final initialMinutes = initialTotalMinutes % 60;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Modifier Révision' : 'Nouvelle Révision'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveForm,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: <Widget>[
              // Sujet
              TextFormField(
                initialValue: _editedItem.subject,
                decoration: const InputDecoration(labelText: 'Matière/Sujet'),
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez fournir un sujet.';
                  }
                  return null;
                },
                onSaved: (value) {
                  _editedItem = _editedItem.copyWith(subject: value!);
                },
              ),
              const SizedBox(height: 16.0),

              // Nombre de Chapitres
              TextFormField(
                initialValue: _editedItem.chaptersCount.toString(),
                decoration: const InputDecoration(labelText: 'Nombre total de chapitres'),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || int.tryParse(value) == null || int.parse(value)! <= 0) {
                    return 'Le nombre doit être supérieur à zéro.';
                  }
                  return null;
                },
                onSaved: (value) {
                  _editedItem = _editedItem.copyWith(chaptersCount: int.parse(value!));
                },
              ),
              const SizedBox(height: 16.0),

              // Champ Chapitres Complétés (UNIQUEMENT en mode Modification)
              if (isEditing)
                TextFormField(
                  initialValue: _editedItem.completedChapters.toString(),
                  decoration: const InputDecoration(labelText: 'Chapitres déjà complétés'),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || int.tryParse(value) == null || int.parse(value)! < 0) {
                      return 'Veuillez entrer un nombre positif valide.';
                    }
                    if (int.parse(value!) > _editedItem.chaptersCount) {
                      return 'Ne peut pas dépasser le nombre total de chapitres.';
                    }
                    return null;
                  },
                  onSaved: (value) {
                    _editedItem = _editedItem.copyWith(completedChapters: int.parse(value!));
                  },
                ),
              if (isEditing) const SizedBox(height: 16.0),

              const Text('Temps MAXIMAL disponible par jour :'),
              const SizedBox(height: 8.0),

              // Saisie du Temps (Heures et Minutes)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Champ Heures
                  Expanded(
                    child: TextFormField(
                      initialValue: initialHours.toString(),
                      decoration: const InputDecoration(labelText: 'Heures (h)'),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || int.tryParse(value) == null || int.parse(value)! < 0) return 'Heures invalides.';
                        return null;
                      },
                      onSaved: (value) {
                        final hours = int.parse(value!);
                        // Reconstituer le double total
                        _editedItem = _editedItem.copyWith(
                          totalAvailableTimeHours: hours.toDouble() + (_editedItem.totalAvailableTimeHours % 1),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 20.0),
                  // Champ Minutes
                  Expanded(
                    child: TextFormField(
                      initialValue: initialMinutes.toString(),
                      decoration: const InputDecoration(labelText: 'Minutes (min)'),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        final minutes = int.tryParse(value ?? '');
                        if (minutes == null || minutes < 0) return 'Veuillez entrer une valeur positive.';
                        return null;
                      },
                      onSaved: (value) {
                        final minutes = int.parse(value!);
                        final hoursPart = _editedItem.totalAvailableTimeHours.floor();
                        // Reconstituer le double total
                        _editedItem = _editedItem.copyWith(
                          totalAvailableTimeHours: hoursPart.toDouble() + (minutes.toDouble() / 60.0),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24.0),

              // Saisie de la Date Limite
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Date Limite (Examen): ${DateFormat('dd/MM/yyyy').format(_editedItem.deadline)}',
                    ),
                  ),
                  TextButton(
                    onPressed: _presentDatePicker,
                    child: const Text('Choisir la date',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 30.0),
              // Bouton d'action
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveForm,
                  child: Text(isEditing ? 'Enregistrer les Modifications' : 'Ajouter la Révision'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}