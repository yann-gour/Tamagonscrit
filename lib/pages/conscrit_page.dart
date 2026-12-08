import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import '../utils/color_processor.dart';
import '../constants/color_palettes.dart';
import '../utils/conscrit_names.dart';
import '../widgets/sprite_sheet_animator.dart';
import '../models/random_event.dart';
import '../constants/stat_weights.dart';
import '../constants/bools_names.dart';
import 'monome_page.dart';
import 'profile_page.dart';
import '../services/notification_service.dart';
import '../services/achievement_service.dart';
import 'package:geolocator/geolocator.dart';
import '../models/location_event.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConscritPage extends StatefulWidget {
  final bool isVisible;
  const ConscritPage({super.key, this.isVisible = true});

  @override
  State<ConscritPage> createState() => _ConscritPageState();
}

class _ConscritPageState extends State<ConscritPage> with AutomaticKeepAliveClientMixin {
  final _supabase = Supabase.instance.client;

  @override
  bool get wantKeepAlive => true;

  bool _isLoading = true;
  String _name = '';
  double _energie = 100.0;
  double _birse = 0.0;
  double _trads = 0.0;
  int _brousoufs = 0;
  bool _hasShown100Jours = false;
  bool _hasShownBapts = false;
  bool _hasShownParrainage = false;
  bool _hasShownPriseEnMs = false;
  bool _hasShownElections = false;
  String? _bools;
  String? _tabagns;
  String? _conscritFams;
  DateTime? _startTime;
  String _currentImage = 'conscrit.png';
  String _activity = 'idle';

  Color _skinColor = ColorPalettes.getRandomSkinColor();
  Color _hairColor = ColorPalettes.getRandomHairColor();
  Color _tshirtColor = ColorPalettes.getRandomClothesColor();
  Color _pantsColor = ColorPalettes.getRandomClothesColor();
  
  Map<String, Uint8List> _imageCache = {};
  bool _isProcessingImages = false;
  bool _hasSavedCompletion = false;

  Timer? _timer;
  bool _isEventDialogOpen = false;
  DateTime? _lastEventTime;
  String? _lastHeureTradDate;
  bool _is508Rotated = false;
  String? _last508DateTriggered;
  DateTime? _lastGpsCheckTime;
  final Set<String> _triggeredLocationEvents = {};
  final Random _random = Random();

  static const Map<String, String> tabagnsFullNames = {
    'Ai': 'KIN (Ai)',
    'An': 'Boquette (An)',
    'Bo': 'Bordel\'s (Bo)',
    'Ch': 'Chalon\'s (Ch)',
    'Cl': 'Clun\'s (Cl)',
    'Li': 'Birse (Li)',
    'Me': 'Siber\'s (Me)',
  };

  @override
  void initState() {
    super.initState();
    NotificationService().requestPermissions();
    _loadTriggeredLocationEvents();
    _fetchConscritState();
  }

  Future<void> _loadTriggeredLocationEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('triggered_location_events') ?? [];
      setState(() {
        _triggeredLocationEvents.addAll(list);
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    _saveStateToSupabase(); // Sauvegarde finale en quittant
    super.dispose();
  }

  void _showTabagnsRequiredDialog() {
    if (!mounted) return;
    _timer?.cancel();

    String? selectedTabagns = ProfilePage.tabagnsList.first;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("C'est la rencale !"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '$_name doit choisir son tabagn\'s :',
                    style: const TextStyle(fontSize: 15),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedTabagns,
                    decoration: const InputDecoration(
                      labelText: 'Tabagn\'s',
                      border: OutlineInputBorder(),
                    ),
                    items: ProfilePage.tabagnsList.map((t) {
                      return DropdownMenuItem<String>(
                        value: t,
                        child: Text(tabagnsFullNames[t] ?? t),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setDialogState(() {
                        selectedTabagns = val;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    if (selectedTabagns != null) {
                      setState(() {
                        _tabagns = selectedTabagns;
                      });
                      _saveStateToSupabase();
                      Navigator.of(dialogContext).pop();
                      if (_birse >= 100.0) {
                        _showCongratulations();
                      } else {
                        _startTimer();
                        if (!_hasShownPriseEnMs) {
                          _schedulePriseEnMsPopup();
                        }
                      }
                    }
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _checkAchievements() {
    if (!mounted) return;
    final service = AchievementService();
    if (_birse >= 100.0) {
      service.unlockAndShowPopup(context, 'a_l_ecole');
    }
    if (_trads >= service.getMaxProgress('aux_trads')) {
      service.unlockAndShowPopup(context, 'aux_trads');
    }
    if (_startTime != null && _birse < 100.0) {
      final elapsedSeconds = DateTime.now().toUtc().difference(_startTime!).inSeconds;
      if (elapsedSeconds >= service.getMaxProgress('aux_sacques') * 3600) {
        service.unlockAndShowPopup(context, 'aux_sacques');
      }
      if (elapsedSeconds >= service.getMaxProgress('aux_lourdes') * 3600) {
        service.unlockAndShowPopup(context, 'aux_lourdes');
      }
    }
    if (_activity == 'chouille') {
      service.unlockAndShowPopup(context, 'a_bacchus');
    }
    if (_brousoufs >= service.getMaxProgress('brousouf')) {
      service.unlockAndShowPopup(context, 'brousouf');
    }
  }

  Future<void> _checkMonomeCountAchievement() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;
      final response = await _supabase
          .from('conscrits')
          .select('id')
          .eq('user_id', user.id);
      final count = (response as List).length;
      if (count >= AchievementService().getMaxProgress('a_la_fraterns') && mounted) {
        AchievementService().unlockAndShowPopup(context, 'a_la_fraterns');
      }
    } catch (e) {
      debugPrint('Erreur vérification du nombre de conscrits pour le succès: $e');
    }
  }

  Future<void> _checkTabagnsAchievements() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final response = await _supabase
          .from('conscrits')
          .select('tabagns')
          .eq('user_id', user.id);

      final List<dynamic> list = response as List<dynamic>;
      final Set<String> userTabagns = {};
      for (var row in list) {
        final t = row['tabagns']?.toString();
        if (t != null && t.isNotEmpty) {
          userTabagns.add(t);
        }
      }

      final tabagnsMap = {
        'Ch': 'monome_ch',
        'An': 'monome_an',
        'Ai': 'monome_ai',
        'Cl': 'monome_cl',
        'Li': 'monome_li',
        'Bo': 'monome_bo',
        'Me': 'monome_me',
      };

      for (var entry in tabagnsMap.entries) {
        if (userTabagns.contains(entry.key) && mounted) {
          await AchievementService().unlockAndShowPopup(context, entry.value);
        }
      }
    } catch (e) {
      debugPrint('Erreur vérification du succès tabagns: $e');
    }
  }

  Future<void> _checkUAIAchievement() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final response = await _supabase
          .from('conscrits')
          .select('tabagns, bools')
          .eq('user_id', user.id);

      final List<dynamic> list = response as List<dynamic>;
      final Set<String> uaiTabagns = {};
      final Set<String> mt2Tabagns = {};
      final Set<String> zt2Tabagns = {};
      final Set<String> me2Tabagns = {};
      for (var row in list) {
        final t = row['tabagns']?.toString();
        final b = row['bools']?.toString();
        if (t != null && t.isNotEmpty && b == 'Zt UAI') {
          uaiTabagns.add(t);
        }
        if (t != null && t.isNotEmpty && b == 'MT') {
          mt2Tabagns.add(t);
        }
        if (t != null && t.isNotEmpty && b == 'Zt AE') {
          zt2Tabagns.add(t);
        }
        if (t != null && t.isNotEmpty && b == 'ME') {
          me2Tabagns.add(t);
        }
      }

      if (uaiTabagns.length >= 7 && mounted) {
        await AchievementService().unlockAndShowPopup(context, 'uai');
      }
      if (mt2Tabagns.length >= 7 && mounted) {
        await AchievementService().unlockAndShowPopup(context, 'mt2');
      }
      if (zt2Tabagns.length >= 7 && mounted) {
        await AchievementService().unlockAndShowPopup(context, 'zt2');
      }
      if (me2Tabagns.length >= 7 && mounted) {
        await AchievementService().unlockAndShowPopup(context, 'me2');
      }
    } catch (e) {
      debugPrint('Erreur vérification du succès UAI/MT2/ZT2/ME2: $e');
    }
  }

  Future<void> _checkCommitsAchievement() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final response = await _supabase
          .from('conscrits')
          .select('bools')
          .eq('user_id', user.id);

      int mtCount = 0;
      int ftCount = 0;
      for (var row in (response as List)) {
        final b = row['bools']?.toString();
        if (b == 'MT') mtCount++;
        if (b == 'FT') ftCount++;
      }

      if (mtCount >= 1 && ftCount >= 4 && mounted) {
        await AchievementService().unlockAndShowPopup(context, 'commits');
      }
    } catch (e) {
      debugPrint('Erreur vérification du succès Commits: $e');
    }
  }

  Future<void> _checkCrapaudAchievement() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;
      final response = await _supabase
          .from('conscrits')
          .select('trads')
          .eq('user_id', user.id);
      for (var row in (response as List)) {
        final trads = (row['trads'] as num?)?.toDouble() ?? 0.0;
        if (trads <= 0.0 && mounted) {
          await AchievementService().unlockAndShowPopup(context, 'crapaud');
          break;
        }
      }
    } catch (e) {
      debugPrint('Erreur vérification du succès Crapaud: $e');
    }
  }

  Future<void> _checkTridentAchievement() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final response = await _supabase
          .from('conscrits')
          .select('bools')
          .eq('user_id', user.id);

      int mtCount = 0;
      int ztAeCount = 0;
      int meCount = 0;
      for (var row in (response as List)) {
        final b = row['bools']?.toString();
        if (b == 'MT') mtCount++;
        if (b == 'Zt AE') ztAeCount++;
        if (b == 'ME') meCount++;
      }

      if (mtCount >= 1 && ztAeCount >= 1 && meCount >= 1 && mounted) {
        await AchievementService().unlockAndShowPopup(context, 'trident');
      }
    } catch (e) {
      debugPrint('Erreur vérification du succès Trident: $e');
    }
  }

  Future<void> _checkColonAchievement() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final response = await _supabase
          .from('conscrits')
          .select('bools, tabagns')
          .eq('user_id', user.id);

      for (var row in (response as List)) {
        final b = row['bools']?.toString();
        final t = row['tabagns']?.toString();
        if (b == 'MT' && t == 'Ch' && mounted) {
          await AchievementService().unlockAndShowPopup(context, 'colon');
          break;
        }
      }
    } catch (e) {
      debugPrint('Erreur vérification du succès Colon: $e');
    }
  }

  Future<void> _fetchConscritState() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final data = await _supabase
          .from('conscrit_state')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      if (data == null) {
        // Création de l'état par défaut si inexistant
        _name = ConscritNames.getRandomName();
        _tabagns = null;
        _hasShown100Jours = false;
        _hasShownBapts = false;
        _startTime = DateTime.now().toUtc();
        await _supabase.from('conscrit_state').insert({
          'user_id': user.id,
          'name': _name,
          'energie': 100.0,
          'birse': 0.0,
          'trads': 0.0,
          'current_gif': 'conscrit.png',
          'activity': 'idle',
          'start_time': _startTime?.toIso8601String(),
          'skin_color': ColorProcessor.colorToHex(_skinColor),
          'hair_color': ColorProcessor.colorToHex(_hairColor),
          'tshirt_color': ColorProcessor.colorToHex(_tshirtColor),
          'pants_color': ColorProcessor.colorToHex(_pantsColor),
          'tabagns': null,
          'fams': null,
          'has_shown_100_jours': false,
          'has_shown_bapts': false,
          'has_shown_parrainage': false,
          'has_shown_prise_en_ms': false,
          'has_shown_elections': false,
          'bools': null,
        });
        _showTabagnsRequiredDialog();
      } else {
        setState(() {
          _name = (data['name'] as String?)?.isNotEmpty == true
              ? data['name'] as String
              : ConscritNames.getRandomName();
          _energie = (data['energie'] as num).toDouble();
          _birse = (data['birse'] as num).toDouble();
          _trads = (data['trads'] as num).toDouble();
          _brousoufs = (data['brousoufs'] as num?)?.toInt() ?? 0;
          _tabagns = data['tabagns'] as String?;
          _conscritFams = data['fams'] as String?;
          _hasShown100Jours = data['has_shown_100_jours'] as bool? ?? false;
          _hasShownBapts = data['has_shown_bapts'] as bool? ?? false;
          _hasShownParrainage = data['has_shown_parrainage'] as bool? ?? false;
          _hasShownPriseEnMs = data['has_shown_prise_en_ms'] as bool? ?? false;
          _hasShownElections = data['has_shown_elections'] as bool? ?? false;
          _bools = data['bools'] as String?;
          
          // Compatibilité : si c'est encore un gif en DB, on force le png
          String gifFromDb = data['current_gif'] as String;
          _currentImage = gifFromDb.replaceAll('.gif', '.png');
          
          _activity = data['activity'] as String;
          _startTime = data['start_time'] != null
              ? DateTime.parse(data['start_time'])
              : null;

          if (data['skin_color'] != null) {
            _skinColor = ColorProcessor.colorFromHex(data['skin_color']);
          }
          if (data['hair_color'] != null) {
            _hairColor = ColorProcessor.colorFromHex(data['hair_color']);
          }
          if (data['tshirt_color'] != null) {
            _tshirtColor = ColorProcessor.colorFromHex(data['tshirt_color']);
          }
          if (data['pants_color'] != null) {
            _pantsColor = ColorProcessor.colorFromHex(data['pants_color']);
          }
        });

        _checkAchievements();
        _checkTabagnsAchievements();
        _checkUAIAchievement();
        _checkCommitsAchievement();
        _checkCrapaudAchievement();
        _checkTridentAchievement();
        _checkColonAchievement();

        if (_tabagns == null || _tabagns!.isEmpty) {
          _showTabagnsRequiredDialog();
        } else {
          // Calcul du temps passé hors-ligne
          if (data['last_updated'] != null) {
            final lastUpdated = DateTime.parse(data['last_updated']);
            final now = DateTime.now().toUtc();
            final differenceInSeconds = now.difference(lastUpdated).inSeconds;

            if (differenceInSeconds >= 30 * 86400 && mounted) {
              AchievementService().unlockAndShowPopup(context, 'aux_disparus');
            }

            if (differenceInSeconds > 0 && _activity != 'idle') {
              _applyOfflineProgress(differenceInSeconds);
            }
          }

          if (_birse >= 100.0) {
            _showCongratulations();
          } else {
            _startTimer();
            if (!_hasShownPriseEnMs) {
              _schedulePriseEnMsPopup();
            }
          }
        }
      }
      
      // On lance la pré-génération de TOUTES les images
      await _preloadAllImages();
      
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur de synchronisation.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _preloadAllImages() async {
    if (_isProcessingImages) return;
    setState(() {
      _isProcessingImages = true;
    });

    final newCache = await ColorProcessor.processAllImagesInBackground(
      newSkinColor: _skinColor,
      newHairColor: _hairColor,
      newTshirtColor: _tshirtColor,
      newPantsColor: _pantsColor,
      isBiaudeWhite: _birse >= 50.0,
    );

    if (mounted) {
      setState(() {
        _imageCache = newCache;
        _isProcessingImages = false;
      });
    }
  }

  void _applyOfflineProgress(int seconds) {
    // Applique les gains/pertes cumulés pendant l'absence
    _processTick(secondsMultiplier: seconds.toDouble());
    // On force une sauvegarde pour enregistrer ce rattrapage
    _saveStateToSupabase();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_activity != 'idle') {
          _processTick(secondsMultiplier: 1.0);
        }
        if (_birse >= 100.0) {
          _showCongratulations();
        } else {
          if (!_isEventDialogOpen && _startTime != null && _bools == null) {
            final elapsedSeconds = DateTime.now().toUtc().difference(_startTime!).inSeconds;
            if (elapsedSeconds >= 3 * 3600) {
              _showElectionsPopup();
            }
          }
          _checkHeureTradEvent();
          _check508Event();
          _checkNolsEvent();
          _checkRandomEvent();
          _checkGpsEvents();
        }
      });
    });
  }

  bool get _isPageVisible {
    if (!widget.isVisible) return false;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return false;
    return true;
  }

  void _checkHeureTradEvent() {
    if (!_isPageVisible || _isEventDialogOpen || _birse >= 100.0 || _isLoading || _isProcessingImages) return;
    if (_tabagns == null || _tabagns!.isEmpty) return;

    final config = tabagnsHeureTrad[_tabagns];
    if (config == null) return;

    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month}-${now.day}';

    if (_lastHeureTradDate == todayStr) return;

    if (now.hour == config.targetHour && now.minute == config.targetMinute) {
      _lastHeureTradDate = todayStr;
      final event = createHeureTradEvent(config.timeDisplay);
      _showEventDialog(event);
    }
  }

  void _check508Event() {
    if (!_isPageVisible || _isEventDialogOpen || _birse >= 100.0 || _isLoading || _isProcessingImages) return;

    final now = DateTime.now();
    final slotKey = '${now.year}-${now.month}-${now.day}-${now.hour}:${now.minute}';

    if (_last508DateTriggered == slotKey) return;

    if ((now.hour == 5 || now.hour == 17) && now.minute == 8) {
      _last508DateTriggered = slotKey;
      _showEventDialog(event508);
      AchievementService().unlockAndShowPopup(context, '508');
    }
  }

  void _checkNolsEvent() {
    if (!_isPageVisible || _isLoading) return;

    final now = DateTime.now();
    if (now.month == 12 && now.day == 25) {
      if (!AchievementService().isUnlocked('nols')) {
        AchievementService().unlockAndShowPopup(context, 'nols');
      }
    }
  }

  void _checkRandomEvent() {
    if (!_isPageVisible || _isEventDialogOpen || _birse >= 100.0 || _isLoading || _isProcessingImages) return;

    if (_lastEventTime != null) {
      final secondsSinceLastEvent = DateTime.now().difference(_lastEventTime!).inSeconds;
      if (secondsSinceLastEvent < 60) return;
    }

    if (_random.nextInt(50) == 0) {
      _lastEventTime = DateTime.now();
      final event = allRandomEvents[_random.nextInt(allRandomEvents.length)];
      _showEventDialog(event);
    }
  }

  Future<void> _checkGpsEvents() async {
    if (!_isPageVisible || _isEventDialogOpen || _birse >= 100.0 || _isLoading || _isProcessingImages) return;

    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month}-${now.day}';
    if (_lastGpsCheckTime != null) {
      if (now.difference(_lastGpsCheckTime!).inSeconds < 30) return;
    }
    _lastGpsCheckTime = now;

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      for (var locEvent in allLocationEvents) {
        await locEvent.resolveCoordinates();
        final trackingKey = '${locEvent.id}_$todayStr';
        if (_triggeredLocationEvents.contains(trackingKey)) continue;

        double distance = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          locEvent.latitude,
          locEvent.longitude,
        );

        if (distance <= locEvent.radiusMeters) {
          _triggeredLocationEvents.add(trackingKey);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setStringList('triggered_location_events', _triggeredLocationEvents.toList());

          _showEventDialog(locEvent.event);
          if (locEvent.achievementId != null && mounted) {
            AchievementService().unlockAndShowPopup(context, locEvent.achievementId!);
          }
          break;
        }
      }
    } catch (e) {
      debugPrint('Erreur géolocalisation GPS: $e');
    }
  }

  void _showEventDialog(RandomEvent event) {
    _isEventDialogOpen = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(event.title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                event.getDescription(_name),
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              ...event.choices.where((choice) {
                if (choice.isAvailable == null) return true;
                final condContext = EventConditionContext(
                  birse: _birse,
                  trads: _trads,
                  brousoufs: _brousoufs,
                );
                return choice.isAvailable!(condContext);
              }).map((choice) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      _handleEventChoiceSelected(event, choice);
                    },
                    style: ElevatedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    child: Text(
                      choice.label,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  void _handleEventChoiceSelected(RandomEvent event, EventChoice choice) {
    final String currentName = _name;

    setState(() {
      final effectContext = EventEffectContext(
        conscritBools: _bools,
        addBirse: (delta) {
          _birse = (_birse + delta).clamp(0.0, 100.0);
        },
        addTrads: (delta) {
          double finalDelta = delta;
          if (_bools == 'MT') {
            if (finalDelta > 0) finalDelta *= 3;
            else if (finalDelta < 0) finalDelta = 0;
          } else if (_bools == 'FT') {
            if (finalDelta > 0) finalDelta *= 2;
            else if (finalDelta < 0) finalDelta *= 0.5;
          } else if (_bools == 'Zt AE' && finalDelta > 0) {
            finalDelta *= 1.5;
          }
          _trads = (_trads + finalDelta).clamp(0.0, 100.0);
        },
        addBrousoufs: (delta) {
          _brousoufs += delta;
        },
        setEnergie: (val) {
          _energie = val.clamp(0.0, 100.0);
        },
        setActivity: (act, img) {
          _activity = act;
          _currentImage = img;
          if (_startTime == null && act != 'idle') {
            _startTime = DateTime.now().toUtc();
          }
        },
        resetState: () {
          _resetState();
        },
      );

      choice.applyEffect(effectContext);
      if (event.id == '508') {
        _is508Rotated = true;
      }
      _checkAchievements();
    });

    _saveStateToSupabase();

    final resultText = choice.getResultText(currentName);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (resultDialogContext) {
        return AlertDialog(
          title: Text(event.title),
          content: Text(resultText),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(resultDialogContext).pop();
                _isEventDialogOpen = false;
                _lastEventTime = DateTime.now();
                if (_birse >= 100.0) {
                  _showCongratulations();
                }
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _processTick({required double secondsMultiplier}) {
    if (_activity == 'idle') return;

    double rateEnergie = _getStatRate('energie');
    double rateBirse = _getStatRate('birse');
    double rateTrads = _getStatRate('trads');

    double effectiveSeconds = secondsMultiplier;
    bool shouldGoIdle = false;
    double limitSeconds =
        double.infinity; // Utilisation de l'infini au lieu de null

    if (_activity == 'ronque') {
      // Ronque s'arrête quand l'énergie atteint 100
      if (rateEnergie > 0) {
        double t = (100.0 - _energie) / rateEnergie;
        if (t < limitSeconds) limitSeconds = t;
      }
    } else {
      // Les autres statuts (birse, monome, chouille, fins, etc.) s'arrêtent uniquement si l'énergie atteint 0
      if (rateEnergie < 0) {
        double t = _energie / (-rateEnergie);
        if (t < limitSeconds) limitSeconds = t;
      }
    }

    // Si une des limites est atteinte dans le temps imparti
    if (limitSeconds != double.infinity && secondsMultiplier >= limitSeconds) {
      effectiveSeconds = limitSeconds;
      shouldGoIdle = true;
    }

    _energie = (_energie + (rateEnergie * effectiveSeconds)).clamp(0.0, 100.0);
    _birse = (_birse + (rateBirse * effectiveSeconds)).clamp(0.0, 100.0);
    _trads = (_trads + (rateTrads * effectiveSeconds)).clamp(0.0, 100.0);

    _checkAchievements();

    // Vérifier si Birse atteint 100
    if (_birse >= 100.0) {
      _activity = 'idle';
      _currentImage = 'conscrit.png';
      _timer?.cancel();
      return;
    }

    // Retour à l'état de repos si la condition d'arrêt est atteinte
    if (shouldGoIdle) {
      _activity = 'idle';
      _currentImage = 'conscrit.png';
      _saveStateToSupabase();
    }
    
    // Popup 100 jours si Birse >= 50 et pas encore affiché
    if (_birse >= 50.0 && !_hasShown100Jours) {
      _show100JoursPopup();
    }

    // Popup Bapt's si Trad's >= 50 et pas encore affiché
    if (_trads >= 50.0 && !_hasShownBapts) {
      _showBaptsPopup();
    }

    // Popup Parrainage si Trad's >= 10 et pas encore affiché
    if (_trads >= 10.0 && !_hasShownParrainage) {
      _showParrainagePopup();
    }

  }

  void _scheduleNotifications() {
    NotificationService().scheduleMilestones(
      energie: _energie,
      birse: _birse,
      trads: _trads,
      activity: _activity,
      name: _name,
    );
  }

  Future<void> _saveStateToSupabase() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      await _supabase.from('conscrit_state').upsert({
        'user_id': user.id,
        'name': _name,
        'energie': _energie,
        'birse': _birse,
        'trads': _trads,
        'brousoufs': _brousoufs,
        'current_gif': _currentImage,
        'activity': _activity,
        'start_time': _startTime?.toIso8601String(),
        'skin_color': ColorProcessor.colorToHex(_skinColor),
        'hair_color': ColorProcessor.colorToHex(_hairColor),
        'tshirt_color': ColorProcessor.colorToHex(_tshirtColor),
        'pants_color': ColorProcessor.colorToHex(_pantsColor),
        'tabagns': _tabagns,
        'fams': _conscritFams,
        'has_shown_100_jours': _hasShown100Jours,
        'has_shown_bapts': _hasShownBapts,
        'has_shown_parrainage': _hasShownParrainage,
        'has_shown_prise_en_ms': _hasShownPriseEnMs,
        'has_shown_elections': _hasShownElections,
        'bools': _bools,
        // last_updated est géré automatiquement par le trigger Supabase ou default now() si update classique
      });

      try {
        final bucque = user.userMetadata?['bucque']?.toString() ?? '';
        final fams = user.userMetadata?['fams']?.toString();
        final proms = user.userMetadata?['proms'] != null
            ? int.tryParse(user.userMetadata!['proms'].toString())
            : null;

        await _supabase.from('profiles').upsert({
          'id': user.id,
          'bucque': bucque,
          if (fams != null && fams.isNotEmpty) 'fams': fams,
          if (_tabagns != null && _tabagns!.isNotEmpty) 'tabagns': _tabagns,
          'proms': proms,
          'brousoufs': _brousoufs,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });
      } catch (e) {
        debugPrint('Erreur synchro brousoufs profiles: $e');
      }

      _scheduleNotifications();
    } catch (e) {
      debugPrint('Erreur de sauvegarde: $e');
    }
  }

  void _showExhaustedDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Conscrit épuisé !'),
          content: const Text(
            'Ton conscrit n\'a plus d\'énergie ! Il doit ronquer pour se reposer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _toggleActivity(String newActivity, String newImage) {
    if (_energie <= 0 && (newActivity == 'birse' || newActivity == 'monome')) {
      _showExhaustedDialog();
      return;
    }

    setState(() {
      if (_startTime == null && newActivity != 'idle') {
        _startTime = DateTime.now().toUtc();
      }

      if (_activity == newActivity) {
        // Clic sur l'activité en cours : on arrête tout
        _activity = 'idle';
        _currentImage = 'conscrit.png';
      } else {
        // Changement d'activité
        _activity = newActivity;
        _currentImage = newImage;
      }
    });
    // Plus besoin de recalculer l'image, elle est déjà dans _imageCache !
    // On sauvegarde l'état en base de données dès qu'on change d'activité
    _saveStateToSupabase();
    _checkAchievements();
  }

  Future<void> _saveCompletedConscrit(String rank, int seconds) async {
    if (_hasSavedCompletion) return;
    _hasSavedCompletion = true;

    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      await _supabase.from('conscrits').insert({
        'user_id': user.id,
        'name': _name,
        'trads': _trads,
        'rank': rank,
        'skin_color': ColorProcessor.colorToHex(_skinColor),
        'hair_color': ColorProcessor.colorToHex(_hairColor),
        'tshirt_color': ColorProcessor.colorToHex(_tshirtColor),
        'pants_color': ColorProcessor.colorToHex(_pantsColor),
        'duration_seconds': seconds,
        'tabagns': _tabagns,
        'fams': _conscritFams,
        'bools': _bools,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      debugPrint('Conscrit terminé enregistré avec succès dans Supabase.');
      // Rafraîchir immédiatement le monôme
      monomeRefreshNotifier.value++;
      _checkMonomeCountAchievement();
      _checkTabagnsAchievements();
      _checkUAIAchievement();
      _checkCommitsAchievement();
      _checkCrapaudAchievement();
      _checkTridentAchievement();
      _checkColonAchievement();
    } catch (e) {
      debugPrint('Erreur lors de la sauvegarde du conscrit terminé: $e');
    }
  }

  void _showCongratulations() {
    if (!mounted) return;
    _checkAchievements();

    final int seconds = _startTime != null
        ? DateTime.now().toUtc().difference(_startTime!).inSeconds
        : 0;

    String def;
    if (_trads < 10) {
      def = "crapaud";
    } else if (_trads < 30) {
      def = "pek's";
    } else if (_trads < 70) {
      def = "trad's";
    } else {
      def = "ber's";
    }

    _saveCompletedConscrit(def, seconds);
    final formattedDuration = _formatDurationWithSeconds(seconds);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Félicitations !'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bravo ! Ton conscrit $_name a eu son Zcu en $formattedDuration et est $def !',
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () async {
                  final uri = Uri.parse('https://chat.whatsapp.com/CV3OEQGGt4XJDBJcripnqq');
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.open_in_new,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Il est maintenant prêt à rejoindre les JP !',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          decoration: TextDecoration.underline,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _resetState();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _show100JoursPopup() {
    if (!mounted) return;

    // Met le conscrit au repos (stoppe la jauge de trad's pour éviter des bugs)
    setState(() {
      _hasShown100Jours = true;
      _activity = 'idle';
      _currentImage = 'conscrit.png';
    });
    _timer?.cancel();
    _saveStateToSupabase();

    // On lance la génération des assets avec la biaude blanche
    // Le spinner tournera sous le popup
    _preloadAllImages();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text("C'est les 100 jours !"),
          content: const Text("Ton conscrit a obtenu sa blanche !"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                // Relancer le timer d'idle
                _startTimer();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _showBaptsPopup() {
    if (!mounted) return;

    // Met le conscrit au repos
    setState(() {
      _hasShownBapts = true;
      _activity = 'idle';
      _currentImage = 'conscrit.png';
    });
    _timer?.cancel();
    _saveStateToSupabase();

    final textController = TextEditingController(text: _name);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text("C'est le Bapt's !"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Ton conscrit est bapt'sé ! On peut maintenant choisir sa bucque !",
              ),
              const SizedBox(height: 16),
              TextField(
                controller: textController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Bucque',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                final newName = textController.text.trim();
                if (newName.isNotEmpty) {
                  setState(() {
                    _name = newName;
                  });
                  _saveStateToSupabase();
                }
                Navigator.of(context).pop();
                _startTimer();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showParrainagePopup() async {
    if (!mounted) return;

    // Met le conscrit au repos
    setState(() {
      _hasShownParrainage = true;
      _activity = 'idle';
      _currentImage = 'conscrit.png';
    });
    _timer?.cancel();
    _saveStateToSupabase();

    List<String> randomFams = [];
    String? playerFams = _supabase.auth.currentUser?.userMetadata?['fams']?.toString();

    try {
      final response = await _supabase.from('profiles').select('fams').not('fams', 'is', null);
      final List<dynamic> data = response as List<dynamic>;
      final Set<String> allFams = data
          .map((row) => row['fams']?.toString().trim())
          .where((f) => f != null && f.isNotEmpty)
          .cast<String>()
          .toSet();

      if (playerFams != null && playerFams.trim().isNotEmpty) {
        allFams.remove(playerFams.trim());
      }

      final List<String> availableFams = allFams.toList()..shuffle();
      randomFams = availableFams.take(2).toList();
    } catch (e) {
      debugPrint('Erreur fetch fams: $e');
    }

    if (!mounted) return;

    List<String> options = [];
    if (playerFams != null && playerFams.trim().isNotEmpty) {
      options.add(playerFams.trim());
    }
    options.addAll(randomFams);

    // Compléter s'il n'y a pas assez d'options
    final defaultFamsList = ['57', '73', '101', '124', '42', '69'];
    int i = 0;
    while (options.length < 3) {
      if (!options.contains(defaultFamsList[i])) {
        options.add(defaultFamsList[i]);
      }
      i++;
    }

    // Mélanger pour que la fam's du joueur ne soit pas toujours la première
    options.shuffle();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text("C'est le parrainage !"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Ton conscrit est parrainé ! On peut maintenant choisir sa fam's !",
              ),
              const SizedBox(height: 16),
              ...options.map((fam) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _conscritFams = fam;
                    });
                    _saveStateToSupabase();
                    Navigator.of(context).pop();
                    _startTimer();
                  },
                  child: Text("Fam's $fam"),
                ),
              )),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showElectionsPopup() async {
    if (!mounted) return;
    
    setState(() {
      _hasShownElections = true;
      _activity = 'idle';
      _currentImage = 'conscrit.png';
    });
    _timer?.cancel();
    _saveStateToSupabase();

    List<String> possibleBools = [];
    if (_trads > 90.0) possibleBools.add('MT');
    if (_trads > 50.0) possibleBools.add('FT');
    if (_birse > 30.0 && _trads > 30.0) possibleBools.add('Zt AE');
    possibleBools.add("ME");
    possibleBools.add("Grip's");
    if (_trads > 10.0) possibleBools.add("Zt Guinche");
    if (_trads > 10.0) possibleBools.add("Zt Foy's");
    possibleBools.add("Zt UAI");
    possibleBools.add("Zt Cvi's");
    if (_birse > 50.0) possibleBools.add("Zt AMJE");

    possibleBools.shuffle();
    List<String> choices = possibleBools.take(3).toList();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text("Elections !"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text("C'est les élections ! Pour quel bool's $_name se présente ?"),
              const SizedBox(height: 16),
              ...choices.map((choice) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _bools = choice;
                    });
                    _saveStateToSupabase();
                    Navigator.of(context).pop();
                    _startTimer();
                  },
                  child: Text(BoolsNames.getDisplayName(choice, _tabagns)),
                ),
              )).toList(),
            ],
          ),
        );
      },
    );
  }

  void _schedulePriseEnMsPopup() {
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted && !_hasShownPriseEnMs) {
        _showPriseEnMsPopup();
      }
    });
  }

  void _showPriseEnMsPopup() {
    if (!mounted || _hasShownPriseEnMs) return;

    setState(() {
      _hasShownPriseEnMs = true;
      _activity = 'idle';
      _currentImage = 'conscrit.png';
    });
    _timer?.cancel();
    _saveStateToSupabase();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text("C'est la prise en m's !"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text("Ton conscrit est en prise en m's ! Quelle est sa réaction ?"),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _birse = (_birse + 30.0).clamp(0.0, 100.0);
                    _energie = (_energie - 20.0).clamp(0.0, 100.0);
                  });
                  _saveStateToSupabase();
                  Navigator.of(context).pop();
                  if (_birse >= 100.0) {
                    _showCongratulations();
                  } else {
                    _startTimer();
                  }
                },
                child: const Text("Il est fatigué, il va retourner birser juste après.", textAlign: TextAlign.center),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  _startTimer();
                },
                child: const Text("Il est indifférent, il va retourner dormir.", textAlign: TextAlign.center),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _trads = (_trads + 40.0).clamp(0.0, 100.0);
                    _energie = (_energie - 30.0).clamp(0.0, 100.0);
                  });
                  _saveStateToSupabase();
                  Navigator.of(context).pop();
                  if (_birse >= 100.0) {
                    _showCongratulations();
                  } else {
                    _startTimer();
                  }
                },
                child: const Text("Il adore ! Il va débriefer avec ses cop's.", textAlign: TextAlign.center),
              ),
            ],
          ),
        );
      },
    );
  }

  void _resetState() {
    _hasSavedCompletion = false;
    setState(() {
      _hasShown100Jours = false;
      _hasShownBapts = false;
      _hasShownParrainage = false;
      _hasShownPriseEnMs = false;
      _hasShownElections = false;
      _name = ConscritNames.getRandomName();
      _tabagns = null;
      _conscritFams = null;
      _bools = null;
      _energie = 100.0;
      _birse = 0.0;
      _trads = 0.0;
      _activity = 'idle';
      _currentImage = 'conscrit.png';
      _startTime = DateTime.now().toUtc();
      _skinColor = ColorPalettes.getRandomSkinColor();
      _hairColor = ColorPalettes.getRandomHairColor();
      _tshirtColor = ColorPalettes.getRandomClothesColor();
      _pantsColor = ColorPalettes.getRandomClothesColor();
    });
    // On génère les 4 nouvelles images en arrière-plan
    _preloadAllImages();
    _saveStateToSupabase();
    _showTabagnsRequiredDialog();
  }

  double _getStatRate(String stat) {
    double rate = 0.0;
    switch (_activity) {
      case 'birse':
        if (stat == 'energie') rate = -1.0 * StatWeights.weightEnergie;
        if (stat == 'birse') rate = 0.5 * StatWeights.weightBirse;
        if (stat == 'trads') rate = -0.1 * StatWeights.weightTrads;
        break;
      case 'ronque':
        if (stat == 'energie') rate = 1.0 * StatWeights.weightEnergie;
        break;
      case 'monome':
        if (stat == 'energie') rate = -1.0 * StatWeights.weightEnergie;
        if (stat == 'trads') rate = 0.7 * StatWeights.weightTrads;
        break;
      case 'chouille':
        if (stat == 'energie') rate = -2.0 * StatWeights.weightEnergie;
        if (stat == 'birse') rate = -0.2 * StatWeights.weightBirse;
        if (stat == 'trads') rate = 0.4 * StatWeights.weightTrads;
        break;
      case 'fins':
        if (stat == 'energie') rate = 1.0 * StatWeights.weightEnergie;
        if (stat == 'trads') rate = 0.4 * StatWeights.weightTrads;
        break;
      case 'idle':
      default:
        rate = 0.0;
        break;
    }

    if (stat == 'trads') {
      if (_bools == 'MT') {
        if (rate > 0) rate *= 3;
        else if (rate < 0) rate = 0;
      } else if (_bools == 'FT') {
        if (rate > 0) rate *= 2;
        else if (rate < 0) rate *= 0.5;
      } else if (_bools == 'Zt AE' && rate > 0) {
        rate *= 1.5;
      }
    } else if (stat == 'energie') {
      if (rate < 0) {
        if (_bools == 'Zt UAI') rate *= 0.5;
        if (_activity == 'chouille' && _bools == "Zt Foy's") rate = 0.0;
      }
    }
    
    return rate;
  }

  String _formatDurationWithSeconds(int totalSeconds) {
    if (totalSeconds <= 0) return '0s';
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    final List<String> parts = [];
    if (hours > 0) {
      parts.add('$hours ${hours > 1 ? "plombes" : "plombe"}');
    }
    if (minutes > 0 || hours > 0) {
      parts.add('$minutes ${minutes > 1 ? "broquilles" : "broquille"}');
    }
    parts.add('${seconds}s');

    return parts.join(' ');
  }

  String _formatDuration(int totalSeconds) {
    if (totalSeconds <= 0) return '0s';
    if (totalSeconds < 60) {
      return '${totalSeconds}s';
    }
    final minutes = totalSeconds ~/ 60;
    final remainingSeconds = totalSeconds % 60;
    if (minutes < 60) {
      if (remainingSeconds == 0) {
        return '${minutes}m';
      }
      return '${minutes}m ${remainingSeconds}s';
    }
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    if (remainingMinutes == 0) {
      return '${hours}h';
    }
    return '${hours}h ${remainingMinutes}m';
  }

  Widget _buildStatRemainingTime(
    String statKey,
    double value, {
    double fontSize = 12,
    bool includeLeadingSpace = false,
  }) {
    final rate = _getStatRate(statKey);
    if (rate == 0) return const SizedBox.shrink();

    int secondsRemaining = 0;
    Color textColor = Colors.green;

    if (rate < 0) {
      if (value <= 0) return const SizedBox.shrink();
      secondsRemaining = (value / (-rate)).ceil();
      textColor = Colors.red;
    } else if (rate > 0) {
      if (value >= 100.0) return const SizedBox.shrink();
      secondsRemaining = ((100.0 - value) / rate).ceil();
      textColor = Colors.green;
    }

    final formatted = _formatDuration(secondsRemaining);
    final text = includeLeadingSpace ? ' ($formatted)' : formatted;

    return Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: fontSize,
        color: textColor,
      ),
    );
  }

  Widget _buildEnergyRemainingTime() {
    return _buildStatRemainingTime('energie', _energie, fontSize: 10, includeLeadingSpace: true);
  }

  Widget _buildTrendIndicator(String stat, {double iconSize = 20}) {
    final rate = _getStatRate(stat);
    if (rate > 0) {
      return Icon(
        Icons.arrow_upward,
        color: Colors.green,
        size: iconSize,
      );
    } else if (rate < 0) {
      return Icon(
        Icons.arrow_downward,
        color: Colors.red,
        size: iconSize,
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildVerticalGauge(
    String topLabel,
    String bottomLabel,
    String title,
    double value,
    Color color,
    String statKey,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(topLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
        const SizedBox(height: 8),
        SizedBox(
          height: 150,
          width: 30,
          child: RotatedBox(
            quarterTurns: -1,
            child: LinearProgressIndicator(
              value: value / 100.0,
              backgroundColor: color.withValues(alpha: 0.2),
              color: color,
              minHeight: 30,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(bottomLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
        const SizedBox(height: 12),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 2),
                _buildTrendIndicator(statKey, iconSize: 18),
              ],
            ),
            const SizedBox(height: 2),
            _buildStatRemainingTime(statKey, value),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Requis par AutomaticKeepAliveClientMixin
    
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Haut : Titre, Monnaie Brousoufs et Jauge NRJ
          Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Column(
                      children: [
                        const Text(
                          'Mon Conscrit',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        if (_name.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            _name,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          if (_conscritFams != null && _conscritFams!.isNotEmpty)
                            Text(
                              _conscritFams!,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
                              ),
                            ),
                          if (_bools != null && _bools!.isNotEmpty)
                            Text(
                              BoolsNames.getDisplayName(_bools!, _tabagns),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                            ),
                        ],
                      ],
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.amber.shade700, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.amber.withValues(alpha: 0.15),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.monetization_on, color: Colors.amber.shade700, size: 20),
                                const SizedBox(width: 4),
                                Text(
                                  '$_brousoufs',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: _openCvisShop,
                            icon: const Icon(Icons.store, size: 18),
                            label: const Text("Cvi's"),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              minimumSize: Size.zero,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Énergie',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(width: 4),
                  _buildTrendIndicator('energie', iconSize: 22),
                  _buildEnergyRemainingTime(),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: 250,
                child: LinearProgressIndicator(
                  value: _energie / 100.0,
                  backgroundColor: Colors.green.withValues(alpha: 0.2),
                  color: Colors.green,
                  minHeight: 20,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),

          // Milieu : Jauge Birse + GIF + Jauge Trad's
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Jauge Gauche : Birse
              _buildVerticalGauge(
                'Zcu',
                'RKL',
                'Birse',
                _birse,
                Colors.purple,
                'birse',
              ),

              // Image Centrale
              Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.black12, width: 2),
                ),
                child: RotatedBox(
                  quarterTurns: _is508Rotated ? 2 : 0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Image de fond
                        Image.asset(
                          (_tabagns != null && _tabagns!.isNotEmpty)
                              ? 'assets/fond_${_tabagns!.toLowerCase()}.png'
                              : 'assets/fond.png',
                          fit: BoxFit.cover, // Remplit complètement le cadre
                          filterQuality: FilterQuality.none,
                        ),
                        // GIF du Conscrit par-dessus
                        Center(
                          child: _isProcessingImages
                              ? const CircularProgressIndicator()
                              : _imageCache[_currentImage] != null
                                  ? SpriteSheetAnimator(
                                      // Utilisation de l'image cachée
                                      imageBytes: _imageCache[_currentImage]!,
                                      frameCount: 2,
                                      frameDuration:
                                          const Duration(milliseconds: 600),
                                      width: 120,
                                      height: 120,
                                    )
                                  : const Icon(Icons.error, color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Jauge Droite : Trad's
              _buildVerticalGauge(
                'beru',
                'HU',
                "Trad's",
                _trads,
                Colors.orange,
                'trads',
              ),
            ],
          ),

          // Bas : Boutons d'actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildActionButton(
                title: 'Birser',
                icon: Icons.edit,
                activityId: 'birse',
                imageName: 'birse.png',
                color: Colors.purple,
              ),
              _buildActionButton(
                title: 'Ronquer',
                icon: Icons.bed,
                activityId: 'ronque',
                imageName: 'ronque.png',
                color: Colors.blue,
              ),
              _buildActionButton(
                title: 'Monômer',
                icon: Icons.groups,
                activityId: 'monome',
                imageName: 'monome.png',
                color: Colors.orange,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openCvisShop() {
    _isEventDialogOpen = true;
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Cvi's"),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.amber.shade700, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.monetization_on, color: Colors.amber.shade700, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      '$_brousoufs',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                _buildShopItem(
                  dialogContext,
                  name: 'Biffut',
                  icon: Icons.local_cafe,
                  price: 1,
                  onBuy: () {
                    _energie = (_energie + 10).clamp(0.0, 100.0);
                  },
                ),
                _buildShopItem(
                  dialogContext,
                  name: 'Binouze',
                  icon: Icons.sports_bar,
                  price: 1,
                  onBuy: () {
                    _activity = 'chouille';
                    _currentImage = 'chouille.png';
                    if (_startTime == null) _startTime = DateTime.now().toUtc();
                  },
                ),
                _buildShopItem(
                  dialogContext,
                  name: 'Croque-zon',
                  icon: Icons.lunch_dining,
                  price: 2,
                  onBuy: () {
                    _activity = 'fins';
                    _currentImage = 'fins.png';
                    if (_startTime == null) _startTime = DateTime.now().toUtc();
                  },
                ),
                _buildShopItem(
                  dialogContext,
                  name: "Tick's RU",
                  icon: Icons.restaurant,
                  price: 2,
                  onBuy: () {
                    _energie = (_energie + 20).clamp(0.0, 100.0);
                  },
                ),
                _buildShopItem(
                  dialogContext,
                  name: 'Cours particulier',
                  icon: Icons.supervisor_account,
                  price: 30,
                  onBuy: () {
                    _birse = (_birse + 20).clamp(0.0, 100.0);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Fermer'),
            ),
          ],
        );
      },
    ).then((_) {
      _isEventDialogOpen = false;
    });
  }

  Widget _buildShopItem(BuildContext dialogContext, {required String name, required IconData icon, required int price, required VoidCallback onBuy}) {
    final bool canAfford = _brousoufs >= price;
    return ListTile(
      leading: Icon(icon, size: 36),
      title: Text(name),
      subtitle: Text('$price brousoufs'),
      trailing: ElevatedButton(
        onPressed: canAfford ? () {
          setState(() {
            _brousoufs -= price;
            onBuy();
          });
          _saveStateToSupabase();
          _checkAchievements();
          Navigator.of(dialogContext).pop();
        } : null,
        child: const Text('Achat'),
      ),
    );
  }

  Widget _buildActionButton({
    required String title,
    required IconData icon,
    required String activityId,
    required String imageName,
    required MaterialColor color,
  }) {
    final isActive = _activity == activityId;
    return ElevatedButton(
      onPressed: () => _toggleActivity(activityId, imageName),
      style: ElevatedButton.styleFrom(
        backgroundColor: isActive ? color.shade200 : color.shade50,
        foregroundColor: isActive ? color.shade900 : color.shade700,
        side: isActive
            ? BorderSide(color: color.shade800, width: 2)
            : BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        elevation: isActive ? 0 : 2,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon), const SizedBox(height: 4), Text(title)],
      ),
    );
  }
}
