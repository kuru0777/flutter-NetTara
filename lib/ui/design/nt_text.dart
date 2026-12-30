import 'package:flutter/widgets.dart';

/// Yazı düzeni: gövde Barlow, büyük başlık ve adresler Barlow Condensed.
///
/// Barlow yol tabelası ve plaka harflerinden gelir, uzaktan okunsun diye
/// çizilmiştir. Rakamlar eşit genişliktedir; adresler alt alta hizalanır ve
/// tarama sürerken sayılar titremez.
abstract final class NtText {
  static const family = 'Barlow';
  static const condensed = 'BarlowCondensed';
  static const _tabular = [FontFeature.tabularFigures()];

  /// Ekranın tek büyük sözü.
  static const headline = TextStyle(
    fontFamily: condensed,
    fontWeight: FontWeight.w700,
    fontSize: 46,
    height: 1,
    fontFeatures: _tabular,
  );

  static const title = TextStyle(
    fontFamily: condensed,
    fontWeight: FontWeight.w700,
    fontSize: 30,
    height: 1.05,
    fontFeatures: _tabular,
  );

  static const section = TextStyle(
    fontFamily: condensed,
    fontWeight: FontWeight.w700,
    fontSize: 22,
    height: 1.1,
    fontFeatures: _tabular,
  );

  /// Adres ve sayı; boyutu kullanan yer belirler.
  static const number = TextStyle(
    fontFamily: condensed,
    fontWeight: FontWeight.w700,
    height: 1,
    fontFeatures: _tabular,
  );

  static const strong = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w700,
    fontSize: 17,
    height: 1.2,
    fontFeatures: _tabular,
  );

  static const body = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w500,
    fontSize: 16,
    height: 1.35,
    fontFeatures: _tabular,
  );

  static const small = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w500,
    fontSize: 14.5,
    height: 1.35,
    fontFeatures: _tabular,
  );

  static const label = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w600,
    fontSize: 14,
    height: 1.2,
    fontFeatures: _tabular,
  );
}
