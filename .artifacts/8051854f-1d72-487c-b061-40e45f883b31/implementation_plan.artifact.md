# Plan d'implémentation - Ajout du géocodage (Adresse vers Coordonnées)

Ce plan détaille l'intégration du package `geocoding` pour convertir automatiquement des adresses textuelles en coordonnées GPS précises (latitude, longitude).

## Modifications proposées

### Dépendances
#### [MODIFY] [pubspec.yaml](file:///C:/Users/ygour/Documents/GitHub/Tamagonscrit/pubspec.yaml)
- Ajouter `geocoding: ^3.0.0`.

### Modèle et Résolution
#### [MODIFY] [location_event.dart](file:///C:/Users/ygour/Documents/GitHub/Tamagonscrit/lib/models/location_event.dart)
- Ajouter un champ optionnel `address` au modèle `LocationEvent`.
- Ajouter une fonction utilitaire ou une méthode asynchrone pour résoudre l'adresse en coordonnées GPS via `locationFromAddress` (avec repli sur les coordonnées manuelles si le géocodage échoue ou sur le web).

## Plan de vérification

### Tests automatisés
- Exécution de `flutter pub get` et `flutter analyze`.
