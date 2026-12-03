import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTextStyles {
  /// En-têtes principaux de page (ex: "Mon Conscrit", "Gadz'Arts, en monôme !", "Zprom's")
  static TextStyle get pageHeader => GoogleFonts.silkscreen(
        fontSize: 17,
        fontWeight: FontWeight.bold,
      );

  /// Titres de section (ex: "Informations Gadz'arts", "Compte & Sécurité")
  static TextStyle get sectionHeader => GoogleFonts.silkscreen(
        fontSize: 15,
        fontWeight: FontWeight.bold,
      );

  /// Noms et bucques de conscrits ou de joueurs
  static TextStyle get nameAndBucque => GoogleFonts.pressStart2p(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      );

  /// Saisie dans les champs de texte éditables
  static TextStyle get inputText => GoogleFonts.pressStart2p(
        fontSize: 12,
      );

  /// Libellés des onglets (ex: Zprom's TabBar)
  static TextStyle get tabBarLabel => GoogleFonts.silkscreen(
        fontSize: 11,
        fontWeight: FontWeight.bold,
      );

  /// Titre des Popups / Dialogs (ex: "BROUSOUFS !")
  static TextStyle get dialogTitle => GoogleFonts.silkscreen(
        fontSize: 15,
        fontWeight: FontWeight.bold,
      );

  /// Contenu des Popups / Dialogs
  static TextStyle get dialogContent => GoogleFonts.pressStart2p(
        fontSize: 10,
      );
}
