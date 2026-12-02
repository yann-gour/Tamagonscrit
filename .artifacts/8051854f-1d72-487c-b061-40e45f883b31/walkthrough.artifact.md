# Walkthrough - Ajout du géocodage et des événements GPS répétables

Intégration du package `geocoding` pour convertir automatiquement et précisément des adresses textuelles en coordonnées GPS (latitude/longitude), couplée aux événements géolocalisés répétables une fois par jour.

## Modifications réalisées

### 1. Dépendance de Géocodage
- **[pubspec.yaml](file:///C:/Users/ygour/Documents/GitHub/Tamagonscrit/pubspec.yaml)** : Ajout de la dépendance `geocoding: ^3.0.0`.

### 2. Modèle et Résolution d'Adresse
- **[location_event.dart](file:///C:/Users/ygour/Documents/GitHub/Tamagonscrit/lib/models/location_event.dart)** :
  - Ajout du champ optionnel `address` à `LocationEvent`.
  - Ajout de la méthode asynchrone `resolveCoordinates()` utilisant `locationFromAddress` du package `geocoding` pour obtenir des coordonnées GPS exactes à partir de l'adresse textuelle, avec repli sur les coordonnées de secours en cas d'erreur.
  - Adresses renseignées pour **Iéna** (`"9bis Av. d'Iéna, 75016 Paris"`) et **Liancourt** (`"2 Av. de la Faïence, 60140 Liancourt"`).

### 3. Intégration et Répétition Quotidienne
- **[conscrit_page.dart](file:///C:/Users/ygour/Documents/GitHub/Tamagonscrit/lib/pages/conscrit_page.dart)** :
  - Appel automatique de `resolveCoordinates()` avant la vérification de la distance.
  - Suivi des déclenchements indexé par date (`eventId_YYYY-MM-DD`) pour permettre une répétition **une fois par jour**.

## Résultats de validation
- **`flutter analyze`** : Succès (0 erreurs).
