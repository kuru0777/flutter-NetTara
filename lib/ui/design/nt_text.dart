import 'package:flutter/widgets.dart';

/// Yazı düzeni: tek aile, Sora.
///
/// Geniş ve açık harfleri küçük ekranda, uzaktan okunur. Rakamlar eşit
/// genişliktedir; adresler alt alta hizalanır ve tarama sürerken titremez.
abstract final class NtText {
  static const family = 'Sora';
  static const _tabular = [FontFeature.tabularFigures()];

  /// Ekranın tek büyük sözü.
  static const headline = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w700,
    fontSize: 32,
    height: 1.15,
    letterSpacing: -0.8,
    fontFeatures: _tabular,
  );

  static const title = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w700,
    fontSize: 24,
    height: 1.2,
    letterSpacing: -0.5,
    fontFeatures: _tabular,
  );

  static const section = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w700,
    fontSize: 17,
    height: 1.25,
    letterSpacing: -0.2,
    fontFeatures: _tabular,
  );

  /// Adres ve sayı; boyutu kullanan yer belirler.
  static const number = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w700,
    height: 1.1,
    letterSpacing: -0.4,
    fontFeatures: _tabular,
  );

  static const strong = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w600,
    fontSize: 15,
    height: 1.3,
    fontFeatures: _tabular,
  );

  static const body = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w400,
    fontSize: 14.5,
    height: 1.45,
    fontFeatures: _tabular,
  );

  static const small = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w400,
    fontSize: 13,
    height: 1.4,
    fontFeatures: _tabular,
  );

  static const label = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w600,
    fontSize: 13,
    height: 1.25,
    fontFeatures: _tabular,
  );
}
