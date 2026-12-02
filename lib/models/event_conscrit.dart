class EventConscrit {
  final String id;
  final String bucque;
  final String fams;
  final int proms;
  final String? tabagns;
  final double trads;
  final String achievementId;
  final String spriteAsset;

  const EventConscrit({
    required this.id,
    required this.bucque,
    required this.fams,
    required this.proms,
    this.tabagns,
    this.trads = 100.0,
    required this.achievementId,
    required this.spriteAsset,
  });
}

class EventConscrits {
  static const List<EventConscrit> all = [
    EventConscrit(
      id: 'larochefoucs',
      bucque: "Larochefouc's",
      fams: '0',
      proms: 0,
      trads: 100.0,
      tabagns: 'Lianc\'s',
      achievementId: 'le_duc',
      spriteAsset: 'assets/sprite_duc.png',
    ),
    EventConscrit(
      id: 'tatoulu',
      bucque: 'Tatoulu',
      fams: '7',
      proms: 190,
      tabagns: 'Ai',
      trads: 100.0,
      achievementId: 'iena',
      spriteAsset: 'assets/sprite_tatoulu.png',
    ),
    EventConscrit(
      id: 'nols',
      bucque: "Papa Nol's",
      fams: '0',
      proms: 0,
      achievementId: 'nols',
      spriteAsset: 'assets/sprite_nols.png',
    ),
  ];

  static EventConscrit? findByBucque(String? name) {
    if (name == null || name.isEmpty) return null;
    final cleanName = name.trim().toLowerCase();
    for (final conscrit in all) {
      if (conscrit.bucque.trim().toLowerCase() == cleanName) {
        return conscrit;
      }
    }
    return null;
  }

  static EventConscrit? findById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final conscrit in all) {
      if (conscrit.id == id) {
        return conscrit;
      }
    }
    return null;
  }
}
