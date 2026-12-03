import 'random_event.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter/foundation.dart';

class LocationEvent {
  final String id;
  final String? address;
  double latitude;
  double longitude;
  final double radiusMeters;
  final RandomEvent event;
  final String? achievementId;
  bool _isGeocoded = false;

  LocationEvent({
    required this.id,
    this.address,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.event,
    this.achievementId,
  });

  /// Résout l'adresse en coordonnées GPS précises via le package geocoding si disponible.
  /// En cas d'échec ou sur le web, utilise les coordonnées de secours (hardcodées).
  Future<void> resolveCoordinates() async {
    if (_isGeocoded || address == null || address!.isEmpty || kIsWeb) {
      _isGeocoded = true;
      return;
    }
    try {
      List<Location> locations = await locationFromAddress(address!);
      if (locations.isNotEmpty) {
        latitude = locations.first.latitude;
        longitude = locations.first.longitude;
      }
    } catch (e) {
      // Utilisation silencieuse des coordonnées hardcodées de secours en cas d'indisponibilité du service natif
    } finally {
      _isGeocoded = true;
    }
  }
}

// Événement Iéna (Hôtel des Arts et Métiers, 9bis Av. d'Iéna, 75016 Paris)
final LocationEvent ienaLocationEvent = LocationEvent(
  id: 'iena_location',
  address: "9bis Av. d'Iéna, 75016 Paris",
  latitude: 48.86514,
  longitude: 2.29432,
  radiusMeters: 100.0,
  achievementId: 'iena',
  event: RandomEvent(
    id: 'iena_event',
    title: 'Iéna',
    getDescription: (name) => 'Bienvenue à l\'Hôtel des Arts et Métiers !',
    choices: [
      EventChoice(
        label: 'Frat\'s !',
        getResultText: (name) => '$name est allé voir l\'archi Tatoulu !',
        applyEffect: (context) {
          context.addTrads(50.0);
        },
      ),
    ],
  ),
);

// Événement Liancourt (2 Av. de la Faïence, 60140 Liancourt)
final LocationEvent liancourtLocationEvent = LocationEvent(
  id: 'liancourt_location',
  address: "2 Av. de la Faïence, 60140 Liancourt",
  latitude: 49.3308,
  longitude: 2.4675,
  radiusMeters: 100.0,
  achievementId: 'liancourt',
  event: RandomEvent(
    id: 'liancourt_event',
    title: 'Liancourt',
    getDescription: (name) => 'Bienvenue à Liancourt !',
    choices: [
      EventChoice(
        label: 'Frat\'s !',
        getResultText: (name) => '$name se fait usiner à la ferme !',
        applyEffect: (context) {
          context.addTrads(100.0);
        },
      ),
    ],
  ),
);

// Liste extensible pour ajouter facilement de futurs événements GPS
final List<LocationEvent> allLocationEvents = [
  ienaLocationEvent,
  liancourtLocationEvent,
];
