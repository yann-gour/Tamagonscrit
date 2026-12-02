class SkinItem {
  final String id;
  final String name;
  final int zloeilsPrice;
  final String? assetPath;
  final bool isRecolored;
  final String? requiredAchievementId;

  const SkinItem({
    required this.id,
    required this.name,
    required this.zloeilsPrice,
    this.assetPath,
    this.isRecolored = false,
    this.requiredAchievementId,
  });
}

class AvatarSkins {
  static const List<SkinItem> skins = [
    SkinItem(id: 'none', name: 'Aucun', zloeilsPrice: 0),
    SkinItem(
      id: 'bache_bleue',
      name: 'Bâche bleue',
      zloeilsPrice: 100,
      assetPath: 'assets/skin_bache_bleue.png',
    ),
    SkinItem(
      id: 'bache_rouge',
      name: 'Bâche rouge',
      zloeilsPrice: 100,
      assetPath: 'assets/skin_bache_rouge.png',
    ),
    SkinItem(
      id: 'bache_verte',
      name: 'Bâche verte',
      zloeilsPrice: 100,
      assetPath: 'assets/skin_bache_verte.png',
    ),
    SkinItem(
      id: 'bache_perso',
      name: 'Bâche perso',
      zloeilsPrice: 200,
      assetPath: 'assets/skin_bache_perso.png',
      isRecolored: true,
    ),
    SkinItem(
      id: 'cone',
      name: 'Cône 2 chantier',
      zloeilsPrice: 400,
      assetPath: 'assets/skin_cone.png',
      isRecolored: true,
    ),
    SkinItem(
      id: 'cache_boule_perso',
      name: 'Cache boule perso',
      zloeilsPrice: 700,
      assetPath: 'assets/skin_cache_boule_perso.png',
      isRecolored: true,
    ),
    SkinItem(
      id: 'cache_boule_ai',
      name: 'Cache boule (Ai)',
      zloeilsPrice: 200,
      assetPath: 'assets/skin_cache_boule_ai.png',
      requiredAchievementId: 'monome_ai',
    ),
    SkinItem(
      id: 'cache_boule_an',
      name: 'Cache boule (An)',
      zloeilsPrice: 200,
      assetPath: 'assets/skin_cache_boule_an.png',
      requiredAchievementId: 'monome_an',
    ),
    SkinItem(
      id: 'cache_boule_bo',
      name: 'Cache boule (Bo)',
      zloeilsPrice: 200,
      assetPath: 'assets/skin_cache_boule_bo.png',
      requiredAchievementId: 'monome_bo',
    ),
    SkinItem(
      id: 'cache_boule_ch',
      name: 'Cache boule (Ch)',
      zloeilsPrice: 200,
      assetPath: 'assets/skin_cache_boule_ch.png',
      requiredAchievementId: 'monome_ch',
    ),
    SkinItem(
      id: 'cache_boule_cl',
      name: 'Cache boule (Cl)',
      zloeilsPrice: 200,
      assetPath: 'assets/skin_cache_boule_cl.png',
      requiredAchievementId: 'monome_cl',
    ),
    SkinItem(
      id: 'cache_boule_li',
      name: 'Cache boule (Li)',
      zloeilsPrice: 200,
      assetPath: 'assets/skin_cache_boule_li.png',
      requiredAchievementId: 'monome_li',
    ),
    SkinItem(
      id: 'cache_boule_me',
      name: 'Cache boule (Me)',
      zloeilsPrice: 200,
      assetPath: 'assets/skin_cache_boule_me.png',
      requiredAchievementId: 'monome_me',
    ),
    SkinItem(
      id: 'equerre',
      name: 'Équerre',
      zloeilsPrice: 500,
      assetPath: 'assets/skin_equerre.png',
    ),
    SkinItem(
      id: 'fignos',
      name: "Figno's",
      zloeilsPrice: 500,
      assetPath: 'assets/skin_fignos.png',
    ),
    SkinItem(
      id: 'craps',
      name: "Crap's",
      zloeilsPrice: 1000,
      assetPath: 'assets/skin_craps.png',
      requiredAchievementId: 'crapaud',
    ),
    SkinItem(
      id: 'cagoule',
      name: "Cagoul's",
      zloeilsPrice: 1000,
      assetPath: 'assets/skin_cagoule.png',
      requiredAchievementId: 'bn',
    ),
    SkinItem(
      id: 'canaris',
      name: "Canari's",
      zloeilsPrice: 1000,
      assetPath: 'assets/skin_jaune.png',
    ),
    SkinItem(
      id: 'nols',
      name: "Nol's",
      zloeilsPrice: 1000000,
      assetPath: 'assets/skin_nols.png',
      requiredAchievementId: 'nols',
    ),
  ];

  static List<SkinItem> get sortedSkins {
    final list = List<SkinItem>.from(skins);
    list.sort((a, b) {
      final priceComp = a.zloeilsPrice.compareTo(b.zloeilsPrice);
      if (priceComp != 0) return priceComp;
      return a.name.compareTo(b.name);
    });
    return list;
  }

  static SkinItem getSkin(String? skinId) {
    if (skinId == null || skinId.isEmpty) return skins.first;
    return skins.firstWhere(
      (s) => s.id.toLowerCase() == skinId.toLowerCase(),
      orElse: () => skins.first,
    );
  }
}
