import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/achievement_service.dart';
import '../services/audio_service.dart';
import '../constants/skins.dart';
import '../models/event_conscrit.dart';

class CarnsPage extends StatefulWidget {
  const CarnsPage({super.key});

  @override
  State<CarnsPage> createState() => _CarnsPageState();
}

class _CarnsPageState extends State<CarnsPage> with AutomaticKeepAliveClientMixin {
  final AchievementService _achievementService = AchievementService();
  bool _isLoading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    achievementsRefreshNotifier.addListener(_onRefresh);
    _loadData();
  }

  void _onRefresh() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadData() async {
    await _achievementService.loadAchievements();
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    achievementsRefreshNotifier.removeListener(_onRefresh);
    super.dispose();
  }

  String _formatProgressValue(double val) {
    final int iVal = val.toInt();
    if (iVal >= 1000000) {
      final double m = iVal / 1000000.0;
      return m == m.toInt() ? '${m.toInt()}M' : '${m.toStringAsFixed(1)}M';
    }
    if (iVal >= 10000) {
      final double k = iVal / 1000.0;
      return k == k.toInt() ? '${k.toInt()}k' : '${k.toStringAsFixed(1)}k';
    }
    return '$iVal';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final achievements = _achievementService.achievements;
    final unlockedCount = _achievementService.unlockedCount;
    final totalCount = achievements.length;
    final double progress = totalCount > 0 ? unlockedCount / totalCount : 0.0;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Theme(
      data: theme.copyWith(
        textTheme: GoogleFonts.jacquard12TextTheme(theme.textTheme).apply(
          fontSizeFactor: 2.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              "Carn's",
              style: GoogleFonts.jacquard12(fontSize: 48, fontWeight: FontWeight.normal),
            ),
            const SizedBox(height: 6),
            Text(
              "Pages du carn's",
              style: GoogleFonts.jacquard12(fontSize: 28, color: Colors.grey.shade600, fontWeight: FontWeight.normal),
            ),
          const SizedBox(height: 16),
          // Carte de progression globale
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Progression du carn's",
                        style: GoogleFonts.jacquard12(fontWeight: FontWeight.normal, fontSize: 32),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          "$unlockedCount / $totalCount",
                          style: GoogleFonts.jacquard12(
                            fontSize: 24,
                            fontWeight: FontWeight.normal,
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      backgroundColor: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                      color: isDark ? Colors.amber.shade500 : Colors.amber.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Liste des succès
          Expanded(
            child: ListView.builder(
              itemCount: achievements.length,
              itemBuilder: (context, index) {
                final item = achievements[index];
                final isHiddenAndLocked = !item.isUnlocked && item.isHidden;
                final displaySubtitle = isHiddenAndLocked ? "???" : item.subtitle;
                final hasSkin = AvatarSkins.skins.any((s) => s.requiredAchievementId == item.id);
                final hasEventConscrit = EventConscrits.all.any((e) => e.achievementId == item.id);

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6.0),
                  elevation: item.isUnlocked ? 2 : 1,
                  color: Theme.of(context).cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: item.isUnlocked
                        ? BorderSide(color: Colors.amber.shade600, width: 1.5)
                        : BorderSide(color: Colors.grey.shade300, width: 1),
                  ),
                  child: ListTile(
                    onTap: () {
                      if (item.isUnlocked && item.audioPath != null) {
                        AudioService.playAchievementSound(item.audioPath!);
                      }
                    },
                    contentPadding: const EdgeInsets.all(12),
                    leading: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: item.isUnlocked && item.customBackgroundColor != null
                            ? Border.all(color: Colors.grey.shade400, width: 1.5)
                            : null,
                      ),
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: item.isUnlocked
                            ? (item.customBackgroundColor ?? Colors.amber.shade100)
                            : Colors.grey.shade200,
                        child: item.imageUrl != null
                            ? (item.isUnlocked
                                ? ColorFiltered(
                                    colorFilter: ColorFilter.mode(
                                      item.customIconColor ?? Colors.amber.shade900,
                                      BlendMode.srcIn,
                                    ),
                                    child: Image.network(
                                      item.imageUrl!,
                                      width: 32,
                                      height: 32,
                                      fit: BoxFit.contain,
                                      errorBuilder: (context, error, stackTrace) => Icon(
                                        item.icon,
                                        color: item.customIconColor ?? Colors.amber.shade900,
                                        size: 28,
                                      ),
                                    ),
                                  )
                                : ColorFiltered(
                                    colorFilter: const ColorFilter.mode(Colors.grey, BlendMode.srcIn),
                                    child: Image.network(
                                      item.imageUrl!,
                                      width: 32,
                                      height: 32,
                                      fit: BoxFit.contain,
                                      errorBuilder: (context, error, stackTrace) => Icon(
                                        item.icon,
                                        color: Colors.grey.shade500,
                                        size: 28,
                                      ),
                                    ),
                                  ))
                            : Icon(
                                item.icon,
                                color: item.isUnlocked
                                    ? (item.customIconColor ?? Colors.amber.shade900)
                                    : Colors.grey.shade500,
                                size: 28,
                              ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            isHiddenAndLocked ? "???" : item.title,
                            style: GoogleFonts.jacquard12(
                              fontWeight: FontWeight.normal,
                              fontSize: 32,
                              color: item.isUnlocked
                                  ? Theme.of(context).colorScheme.onSurface
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (hasSkin) ...[
                                  Tooltip(
                                    message: 'Débloque un skin',
                                    child: Icon(
                                      Icons.checkroom,
                                      color: isDark ? Colors.purpleAccent : Colors.purple,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                if (hasEventConscrit) ...[
                                  Tooltip(
                                    message: 'Débloque un conscrit événementiel',
                                    child: Icon(
                                      Icons.person,
                                      color: isDark ? Colors.blueAccent : Colors.blue.shade700,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Icon(
                                  Icons.diamond,
                                  color: item.isUnlocked ? Colors.cyan : Colors.grey.shade400,
                                  size: 16,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '+${item.zloeils}',
                                  style: GoogleFonts.jacquard12(
                                    fontSize: 24,
                                    fontWeight: FontWeight.normal,
                                    color: item.isUnlocked ? Colors.cyan : Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.groups,
                                  size: 13,
                                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '${item.unlockPercentage.toStringAsFixed(1)}%',
                                  style: GoogleFonts.jacquard12(
                                    fontSize: 22,
                                    fontWeight: FontWeight.normal,
                                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(width: 8),
                        if (item.isUnlocked)
                          const Icon(Icons.check_circle, color: Colors.green, size: 20)
                        else
                          Icon(Icons.lock, color: Colors.grey.shade500, size: 20),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (displaySubtitle.isNotEmpty) ...[
                            Text(
                              displaySubtitle,
                              style: GoogleFonts.jacquard12(
                                fontSize: 24,
                                fontWeight: FontWeight.normal,
                                color: item.isUnlocked
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          if (!item.isHidden) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: item.maxProgress > 0
                                          ? (item.currentProgress / item.maxProgress).clamp(0.0, 1.0)
                                          : 0.0,
                                      minHeight: 6,
                                      backgroundColor: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                                      color: item.isUnlocked
                                          ? (isDark ? Colors.amber.shade500 : Colors.amber.shade700)
                                          : Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${_formatProgressValue(item.currentProgress)} / ${_formatProgressValue(item.maxProgress)}',
                                  style: GoogleFonts.jacquard12(
                                    fontSize: 22,
                                    fontWeight: FontWeight.normal,
                                    color: item.isUnlocked
                                        ? (isDark ? Colors.amber.shade400 : Colors.amber.shade800)
                                        : (isDark ? Colors.grey.shade300 : Colors.grey.shade700),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                          ],
                          Text(
                            item.isUnlocked ? item.description : "???",
                            style: GoogleFonts.jacquard12(
                              fontSize: 24,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.normal,
                              color: item.isUnlocked
                                  ? Theme.of(context).textTheme.bodyMedium?.color
                                  : Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
    );
  }
}
