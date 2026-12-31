import 'package:flutter/widgets.dart';

/// Uygulamanın tek ikon seti: Tabler Icons 3.65 (MIT, bkz.
/// `assets/fonts/LICENSE-tabler.txt`).
///
/// `NetTaraIcons.ttf` yalnızca burada adı geçen simgeleri taşır. Yeni simge
/// eklemek için yazı tipi Tabler'ın `tabler-icons-outline.ttf` dosyasından
/// yeniden kırpılmalıdır.
abstract final class NtIcons {
  static const _family = 'NetTaraIcons';

  /// Tabler: `device-cctv`
  static const camera = IconData(0xee74, fontFamily: _family);

  /// Tabler: `server-2`
  static const recorder = IconData(0xf07c, fontFamily: _family);

  /// Tabler: `topology-star-3`
  static const networkSwitch = IconData(0xf5e1, fontFamily: _family);

  /// Tabler: `router`
  static const router = IconData(0xeb18, fontFamily: _family);

  /// Tabler: `access-point`
  static const accessPoint = IconData(0xed1b, fontFamily: _family);

  /// Tabler: `printer`
  static const printer = IconData(0xeb0e, fontFamily: _family);

  /// Tabler: `database`
  static const storage = IconData(0xea88, fontFamily: _family);

  /// Tabler: `device-landline-phone`
  static const voipPhone = IconData(0xf649, fontFamily: _family);

  /// Tabler: `device-laptop`
  static const computer = IconData(0xeb64, fontFamily: _family);

  /// Tabler: `device-mobile`
  static const mobile = IconData(0xea8a, fontFamily: _family);

  /// Tabler: `device-tv`
  static const media = IconData(0xea8d, fontFamily: _family);

  /// Tabler: `smart-home`
  static const smartHome = IconData(0xecde, fontFamily: _family);

  /// Tabler: `battery-charging`
  static const ups = IconData(0xea33, fontFamily: _family);

  /// Tabler: `engine`
  static const industrial = IconData(0xef7e, fontFamily: _family);

  /// Tabler: `stack-2`
  static const virtualMachine = IconData(0xeef7, fontFamily: _family);

  /// Tabler: `question-mark`
  static const unknownDevice = IconData(0xec9d, fontFamily: _family);

  /// Tabler: `network`
  static const network = IconData(0xf09f, fontFamily: _family);

  /// Tabler: `sitemap`
  static const map = IconData(0xeb9d, fontFamily: _family);

  /// Tabler: `history`
  static const history = IconData(0xebea, fontFamily: _family);

  /// Tabler: `book-2`
  static const guide = IconData(0xefc5, fontFamily: _family);

  /// Tabler: `settings`
  static const settings = IconData(0xeb20, fontFamily: _family);

  /// Tabler: `radar-2`
  static const scan = IconData(0xf016, fontFamily: _family);

  /// Tabler: `player-stop`
  static const stop = IconData(0xed4a, fontFamily: _family);

  /// Tabler: `refresh`
  static const refresh = IconData(0xeb13, fontFamily: _family);

  /// Tabler: `search`
  static const search = IconData(0xeb1c, fontFamily: _family);

  /// Tabler: `arrows-sort`
  static const sort = IconData(0xeb5a, fontFamily: _family);

  /// Tabler: `x`
  static const close = IconData(0xeb55, fontFamily: _family);

  /// Tabler: `check`
  static const check = IconData(0xea5e, fontFamily: _family);

  /// Tabler: `circle-check`
  static const checkCircle = IconData(0xea67, fontFamily: _family);

  /// Tabler: `copy`
  static const copy = IconData(0xea7a, fontFamily: _family);

  /// Tabler: `external-link`
  static const external = IconData(0xea99, fontFamily: _family);

  /// Tabler: `share-2`
  static const share = IconData(0xf799, fontFamily: _family);

  /// Tabler: `file-type-pdf`
  static const pdf = IconData(0xfb10, fontFamily: _family);

  /// Tabler: `file-type-csv`
  static const csv = IconData(0xfb09, fontFamily: _family);

  /// Tabler: `json`
  static const json = IconData(0xf7b2, fontFamily: _family);

  /// Tabler: `file-text`
  static const text = IconData(0xeaa2, fontFamily: _family);

  /// Tabler: `camera-plus`
  static const cameraPlus = IconData(0xec3b, fontFamily: _family);

  /// Tabler: `arrows-exchange`
  static const swap = IconData(0xf1f4, fontFamily: _family);

  /// Tabler: `trash`
  static const trash = IconData(0xeb41, fontFamily: _family);

  /// Tabler: `arrow-left`
  static const back = IconData(0xea19, fontFamily: _family);

  /// Tabler: `chevron-right`
  static const chevronRight = IconData(0xea61, fontFamily: _family);

  /// Tabler: `chevron-down`
  static const chevronDown = IconData(0xea5f, fontFamily: _family);

  /// Tabler: `chevron-up`
  static const chevronUp = IconData(0xea62, fontFamily: _family);

  /// Tabler: `arrow-right`
  static const arrowRight = IconData(0xea1f, fontFamily: _family);

  /// Tabler: `alert-triangle`
  static const warning = IconData(0xea06, fontFamily: _family);

  /// Tabler: `shield-check`
  static const shield = IconData(0xeb22, fontFamily: _family);

  /// Tabler: `info-circle`
  static const info = IconData(0xeac5, fontFamily: _family);

  /// Tabler: `plus`
  static const plus = IconData(0xeb0b, fontFamily: _family);

  /// Tabler: `minus`
  static const minus = IconData(0xeaf2, fontFamily: _family);

  /// Tabler: `tag`
  static const tag = IconData(0x10096, fontFamily: _family);

  /// Tabler: `clock`
  static const clock = IconData(0xea70, fontFamily: _family);

  /// Tabler: `repeat`
  static const repeat = IconData(0xeb72, fontFamily: _family);

  /// Tabler: `bolt`
  static const bolt = IconData(0xea38, fontFamily: _family);

  /// Tabler: `bulb`
  static const bulb = IconData(0xea51, fontFamily: _family);

  /// Tabler: `world`
  static const world = IconData(0xeb54, fontFamily: _family);

  /// Tabler: `mail`
  static const mail = IconData(0xeae5, fontFamily: _family);

  /// Tabler: `lock-open`
  static const unlock = IconData(0xeae1, fontFamily: _family);

  /// Tabler: `lock`
  static const lock = IconData(0xeae2, fontFamily: _family);

  /// Tabler: `plug-connected-x`
  static const plugOff = IconData(0xf0a0, fontFamily: _family);

  /// Tabler: `plug-connected`
  static const plug = IconData(0xf00a, fontFamily: _family);

  /// Tabler: `git-compare`
  static const compare = IconData(0xeab4, fontFamily: _family);

  /// Tabler: `playlist-add`
  static const listAdd = IconData(0xf008, fontFamily: _family);

  /// Tabler: `filter-off`
  static const filterOff = IconData(0xed2c, fontFamily: _family);

  /// Tabler: `video`
  static const video = IconData(0xed22, fontFamily: _family);

  /// Tabler: `license`
  static const license = IconData(0xebc0, fontFamily: _family);

  /// Tabler: `dots-vertical`
  static const more = IconData(0xea94, fontFamily: _family);

  /// Tabler: `device-desktop`
  static const deviceDesktop = IconData(0xea89, fontFamily: _family);
}
