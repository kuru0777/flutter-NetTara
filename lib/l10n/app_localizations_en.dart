// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTagline => 'What is on the network, which address is free';

  @override
  String get navScan => 'Network';

  @override
  String get navMap => 'Map';

  @override
  String get navHistory => 'History';

  @override
  String get navGuide => 'Guide';

  @override
  String get navSettings => 'Settings';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get copy => 'Copy';

  @override
  String copied(String x) {
    return '$x copied';
  }

  @override
  String get add => 'Add';

  @override
  String get change => 'Change';

  @override
  String get remove => 'Remove';

  @override
  String get unknown => 'Unknown';

  @override
  String get unknownDevice => 'Unknown device';

  @override
  String readyHeadline(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n addresses to scan',
      one: '$n address to scan',
    );
    return '$_temp0';
  }

  @override
  String get noNetworkHeadline => 'No network found';

  @override
  String get noNetworkHint =>
      'Connect to a network, or enter a range to scan in Settings.';

  @override
  String scanHeadline(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n devices',
      one: '$n device',
    );
    return '$_temp0';
  }

  @override
  String scanningHeadline(int n) {
    return '$n%';
  }

  @override
  String get stoppedHeadline => 'Scan stopped';

  @override
  String get nothingFoundHeadline => 'No devices found';

  @override
  String get nothingFoundHint =>
      'No address answered. Check the cable and the network, then raise the wait time in Settings and try again.';

  @override
  String get stoppedHint => 'Anything found before you stopped stays here.';

  @override
  String get failedHeadline => 'The scan could not run';

  @override
  String get errorNoNetwork =>
      'No network to scan. Connect to one, or enter a range in Settings.';

  @override
  String errorUnexpected(String x) {
    return 'Something went wrong: $x';
  }

  @override
  String get scanStart => 'Scan network';

  @override
  String get scanAgain => 'Scan again';

  @override
  String get scanStop => 'Stop';

  @override
  String get modeSimple => 'Basic';

  @override
  String get modeAdvanced => 'Advanced';

  @override
  String get modeExtreme => 'Extreme';

  @override
  String get modeSimpleHint => 'Finds the devices on your network.';

  @override
  String get modeAdvancedHint =>
      'Also scans common camera and office networks. Takes longer.';

  @override
  String get modeAdvancedHintOwn =>
      'Scans your own network. Common networks can be switched on in Settings.';

  @override
  String get modeExtremeHint =>
      'Also checks the open ports of every device it finds.';

  @override
  String get phaseIdle => 'Ready';

  @override
  String get phasePreparing => 'Getting ready';

  @override
  String get phaseDiscovering => 'Looking for devices';

  @override
  String get phaseArp => 'Matching MAC addresses';

  @override
  String get phaseHostnames => 'Asking for device names';

  @override
  String get phasePorts => 'Checking ports';

  @override
  String get phaseIdentifying => 'Working out device types';

  @override
  String get phaseSaving => 'Saving results';

  @override
  String get phaseCompleted => 'Done';

  @override
  String get phaseCancelled => 'Stopped';

  @override
  String get phaseFailed => 'Failed';

  @override
  String progressDetail(int a, int b) {
    return '$a of $b addresses';
  }

  @override
  String remaining(String x) {
    return '$x left';
  }

  @override
  String durationMinSec(int a, int b) {
    return '$a min $b s';
  }

  @override
  String durationSec(int n) {
    return '$n s';
  }

  @override
  String get chooseNetwork => 'Network to scan';

  @override
  String get networkVirtual => 'virtual';

  @override
  String get networkAuto => 'Choose network';

  @override
  String customRanges(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n custom ranges',
      one: '$n custom range',
    );
    return '$_temp0';
  }

  @override
  String get panelTitle => 'Address panel';

  @override
  String panelFree(String x) {
    return '$x did not answer, it may be free';
  }

  @override
  String panelNotScanned(String x) {
    return '$x has not been scanned yet';
  }

  @override
  String panelReservedNetwork(String x) {
    return '$x is the network address, not for a device';
  }

  @override
  String panelReservedBroadcast(String x) {
    return '$x is the broadcast address, not for a device';
  }

  @override
  String panelFreeRun(String a, String b) {
    return 'Longest free run $a – $b';
  }

  @override
  String get panelNoFree => 'No free address in this block';

  @override
  String get panelHint => 'Tap an address to see if it is taken.';

  @override
  String panelSemantics(String x, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '# addresses taken in block $x',
      one: '# address taken in block $x',
    );
    return '$_temp0';
  }

  @override
  String get searchHint => 'Search IP, MAC, name or port';

  @override
  String get filterAll => 'All';

  @override
  String get filterOnline => 'Answering';

  @override
  String get filterPorts => 'With open ports';

  @override
  String get filterRisky => 'At risk';

  @override
  String get sort => 'Sort';

  @override
  String get sortIp => 'By IP address';

  @override
  String get sortVendor => 'By vendor';

  @override
  String get sortRisk => 'By risk';

  @override
  String get sortResponse => 'By response time';

  @override
  String get noMatch => 'No matching device';

  @override
  String get noMatchHint => 'Change the search or the filter.';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get notAnswering => 'Not answering';

  @override
  String get notAnsweringDetail =>
      'Has an ARP entry but does not answer connections';

  @override
  String get answering => 'Answering';

  @override
  String get newTag => 'New';

  @override
  String get colAddress => 'Address';

  @override
  String get colDevice => 'Device';

  @override
  String get colType => 'Type';

  @override
  String get colPorts => 'Ports';

  @override
  String get selectDevice => 'Pick a device from the list to see its details';

  @override
  String changesHeadlineBoth(int a, int b) {
    return '$a new, $b gone';
  }

  @override
  String changesHeadlineNew(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n new devices',
      one: '$n new device',
    );
    return '$_temp0';
  }

  @override
  String changesHeadlineGone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n devices no longer answer',
      one: '$n device no longer answers',
    );
    return '$_temp0';
  }

  @override
  String get changesHeadlineOther => 'The network has changed';

  @override
  String changesSubtitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n changes since the last scan',
      one: '$n change since the last scan',
    );
    return '$_temp0';
  }

  @override
  String get mobileLimitTitle => 'Most MAC addresses are hidden on phones';

  @override
  String get mobileLimitBody =>
      'Android does not let apps read the ARP table. MAC addresses and vendors appear only for devices that state them: Windows, Ubiquiti, many cameras. If your router has SNMP enabled, turning it on in settings can read them all. Scan from a computer for the full list.';

  @override
  String get webLimitBody =>
      'Browsers have no raw network access, so NetTara cannot scan here.';

  @override
  String get noticePcapMissing =>
      'Switch neighbours could not be read: Npcap is not installed. Get it from npcap.com and tick \"WinPcap API-compatible Mode\".';

  @override
  String noticePcapFailed(String x) {
    return 'Switch neighbours could not be read: $x';
  }

  @override
  String get sectionIdentity => 'Device details';

  @override
  String sectionType(String x) {
    return 'Why we say $x';
  }

  @override
  String get sectionPorts => 'Open ports';

  @override
  String get sectionFindings => 'Security findings';

  @override
  String get sectionPhoto => 'Mounting photo';

  @override
  String get sectionLabel => 'Label and note';

  @override
  String get sectionNeighbor => 'The switch you are plugged into';

  @override
  String get fieldIp => 'IP address';

  @override
  String get fieldMac => 'MAC address';

  @override
  String get fieldVendor => 'Vendor';

  @override
  String get fieldHostname => 'Network name';

  @override
  String get fieldStatus => 'Status';

  @override
  String get fieldResponse => 'Response time';

  @override
  String get fieldArp => 'Address entry';

  @override
  String get fieldFirstSeen => 'First seen';

  @override
  String get fieldLastSeen => 'Last seen';

  @override
  String get fieldType => 'Type';

  @override
  String get fieldConfidence => 'Confidence';

  @override
  String get fieldModel => 'Model';

  @override
  String get fieldPort => 'Port';

  @override
  String get fieldCapabilities => 'Capabilities';

  @override
  String get fieldPlatform => 'Platform';

  @override
  String get fieldChassis => 'Chassis ID';

  @override
  String get fieldSoftware => 'Software';

  @override
  String get arpDynamic => 'Dynamic (DHCP)';

  @override
  String get arpStatic => 'Static';

  @override
  String neighborConfirmed(String x) {
    return 'Reported by the switch itself over $x.';
  }

  @override
  String get unknownWhy =>
      'This device did not introduce itself, so its type is unknown.';

  @override
  String get unknownWhyPhone =>
      'This device did not introduce itself. The phone could not read its MAC address, so the vendor is missing too; scanning the same network from a computer usually reveals it.';

  @override
  String get reportOutside => 'Outside the scanned network';

  @override
  String get reportOutsideNote =>
      'The addresses of these devices do not belong to the scanned network. They showed up because they announced themselves; their web pages may not open from this network.';

  @override
  String get outsideNetwork =>
      'The address of this device does not belong to the scanned network. It showed up because it announced itself; its web page may not open from this network.';

  @override
  String get noticeDiscoverySilent =>
      'No camera, printer or router answered the discovery requests. Windows Firewall may be blocking NetTara, so some cameras can be missing. Allow NetTara in the firewall settings and scan again.';

  @override
  String get openWeb => 'Open web page';

  @override
  String get copyRtsp => 'Copy RTSP address';

  @override
  String get rtspLabel => 'RTSP address';

  @override
  String get openGuide => 'Open guide';

  @override
  String get noGuide => 'There is no guide for this device type';

  @override
  String get unknownService => 'Unknown service';

  @override
  String get noPortsChecked => 'Run an Extreme scan to check ports.';

  @override
  String get labelField => 'Label';

  @override
  String get labelHint => 'Camera 3, car park entrance';

  @override
  String get noteField => 'Note';

  @override
  String get noteHint => 'Cable number, mounting place, install date';

  @override
  String get labelNotPersistent =>
      'The MAC address could not be read. The label is saved with this scan and its report, not carried to the next scan.';

  @override
  String get photoAdd => 'Add photo';

  @override
  String get photoHint =>
      'Take a picture of where the camera is mounted, so you need not look for it next time.';

  @override
  String get photoOpenFailed => 'The photo could not be opened';

  @override
  String photoAddFailed(String x) {
    return 'The photo could not be added: $x';
  }

  @override
  String photoRemoveFailed(String x) {
    return 'The photo could not be removed: $x';
  }

  @override
  String get imageGroup => 'Image';

  @override
  String get mapTitle => 'Map';

  @override
  String get mapLive => 'Live';

  @override
  String get mapShowAll => 'Show everything';

  @override
  String lastScan(String x) {
    return 'Last scan $x';
  }

  @override
  String get mapLinks => 'Links';

  @override
  String get mapAddresses => 'Addresses';

  @override
  String get mapRouterUnknown => 'The network itself';

  @override
  String get freeAddresses => 'Free addresses';

  @override
  String get mapEmpty => 'The map is drawn from a scan';

  @override
  String get mapEmptyHint =>
      'Scan the network once and the devices line up here by where they connect.';

  @override
  String get mapMeasured => 'Reported by a switch';

  @override
  String get mapGuessed => 'Guess';

  @override
  String get mapGuessHint =>
      'Solid lines were reported by the switch itself, dashed lines are guesses. For real links, plug the computer into the switch and turn on LLDP/CDP in Settings.';

  @override
  String get thisComputer => 'This computer';

  @override
  String get thisPhone => 'This phone';

  @override
  String get gateway => 'Gateway';

  @override
  String get unknownNeighbor => 'Unknown neighbour';

  @override
  String get historyScans => 'Scans';

  @override
  String get historyDevices => 'Devices';

  @override
  String get historyEmpty => 'No saved scans yet';

  @override
  String get historyEmptyHint =>
      'Every scan is saved here. Compare two of them to see what changed.';

  @override
  String get historyDevicesEmpty => 'No tracked devices yet';

  @override
  String get historyDevicesEmptyHint =>
      'The addresses each device has used build up here, for devices whose MAC can be read.';

  @override
  String historyLoadFailed(String x) {
    return 'The history could not be read: $x';
  }

  @override
  String get historyDetailTitle => 'Scan details';

  @override
  String get compare => 'Compare';

  @override
  String get compareTitle => 'Comparison';

  @override
  String get compareNeedTwo => 'You need two scans to compare';

  @override
  String compareNeedTwoHint(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'There are $n saved scans.',
      one: 'There is $n saved scan.',
    );
    return '$_temp0';
  }

  @override
  String get compareScanA => 'Scan A';

  @override
  String get compareScanB => 'Scan B';

  @override
  String get compareSame =>
      'The same scan is selected twice. Pick two different ones.';

  @override
  String get compareNoChange => 'Nothing changed between these two scans';

  @override
  String get compareNew => 'New';

  @override
  String get compareGone => 'Gone';

  @override
  String get compareIp => 'IP changed';

  @override
  String get compareOpened => 'Ports opened';

  @override
  String get compareClosed => 'Ports closed';

  @override
  String get changeAppeared => 'New device';

  @override
  String get changeDisappeared => 'Device gone';

  @override
  String get changeIp => 'IP changed';

  @override
  String get changePortsOpened => 'New port opened';

  @override
  String get changePortsClosed => 'Port closed';

  @override
  String changeSummaryAppeared(String name, String ip) {
    return '$name ($ip) joined the network';
  }

  @override
  String changeSummaryDisappeared(String name, String ip) {
    return '$name ($ip) no longer answers';
  }

  @override
  String changeSummaryIp(String name, String from, String to) {
    return '$name: was $from, now $to';
  }

  @override
  String changeSummaryOpened(String name, String ip, String ports) {
    return '$ports opened on $name ($ip)';
  }

  @override
  String changeSummaryClosed(String name, String ip, String ports) {
    return '$ports closed on $name ($ip)';
  }

  @override
  String get ipStatic => 'Static';

  @override
  String get ipDynamic => 'Dynamic';

  @override
  String get ipUnknown => 'Unclear';

  @override
  String get confidenceLow => 'Low confidence';

  @override
  String get confidenceMedium => 'Medium confidence';

  @override
  String get confidenceHigh => 'High confidence';

  @override
  String observedDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'watched for $n days',
      one: 'watched for $n day',
    );
    return '$_temp0';
  }

  @override
  String observedHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'watched for $n hours',
      one: 'watched for $n hour',
    );
    return '$_temp0';
  }

  @override
  String distinctIps(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n addresses',
      one: '$n address',
    );
    return '$_temp0';
  }

  @override
  String seenTimes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n times',
      one: '$n time',
    );
    return '$_temp0';
  }

  @override
  String get guideTitle => 'Guide';

  @override
  String get guideCamera => 'Camera';

  @override
  String get guideSwitch => 'Switch';

  @override
  String guideLoadFailed(String x) {
    return 'The guide could not be opened: $x';
  }

  @override
  String get guideSearchHint => 'Search: RTSP, PoE, 554';

  @override
  String guideNoResult(String x) {
    return '\"$x\" is not in the guide';
  }

  @override
  String guideProgress(int a, int b) {
    return '$a of $b steps done';
  }

  @override
  String get guideAllDone => 'All steps done';

  @override
  String get guideReset => 'Reset';

  @override
  String get guideKeyFact => 'Know this first';

  @override
  String get guideExpected => 'Expected result';

  @override
  String get guideFailure => 'If it does not work';

  @override
  String get guideTip => 'Field tip';

  @override
  String get guideDetails => 'Details';

  @override
  String get guideHideDetails => 'Hide details';

  @override
  String get guideMarkDone => 'Mark as done';

  @override
  String get guideScanFirst => 'Scan first, then make a report';

  @override
  String get guideRangesExist => 'These ranges are already added';

  @override
  String guideRangesAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ranges added and will be scanned.',
      one: '$n range added and will be scanned.',
    );
    return '$_temp0 You can remove them in Settings.';
  }

  @override
  String get poeTitle => 'PoE budget';

  @override
  String get poeOpen => 'Open PoE budget';

  @override
  String get poeAddCameras => 'Add cameras';

  @override
  String get poeCameras => 'Cameras';

  @override
  String get poeSwitchBudget => 'Switch PoE budget';

  @override
  String poeEach(int n) {
    return 'about $n W each';
  }

  @override
  String get poeLoad => 'Camera load';

  @override
  String get poeSafeLimit => 'Safe limit (80%)';

  @override
  String get poeRemaining => 'Left';

  @override
  String get poeOk => 'The budget is enough';

  @override
  String get poeTight => 'At the limit, no headroom';

  @override
  String get poeOver => 'Not enough power';

  @override
  String get poeOkAdvice => 'This switch can power the cameras comfortably.';

  @override
  String get poeTightAdvice =>
      'The load is over 80% of the budget. Cameras may drop when IR turns on at night. Use a bigger switch or add an injector.';

  @override
  String get poeOverAdvice =>
      'The load is more than the switch can give. Cameras will come and go. Split them over two switches or use a stronger one.';

  @override
  String get poeNote =>
      'These are typical figures. The exact number is on the camera\'s data sheet.';

  @override
  String get poeFixed => 'Fixed camera (bullet/dome)';

  @override
  String get poeIr => 'IR night vision camera';

  @override
  String get poePtz => 'PTZ, motorised camera';

  @override
  String get poeHeater => 'Outdoor camera with heater';

  @override
  String get decrease => 'Less';

  @override
  String get increase => 'More';

  @override
  String get settingsLook => 'Appearance';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get settingsNetwork => 'Network to scan';

  @override
  String get settingsInterface => 'Network connection';

  @override
  String get settingsInterfaceHint =>
      'If the wrong network is scanned, pick the right one here. Virtual ones like VMware and WSL go last.';

  @override
  String get settingsInterfaceNone => 'No connected network found';

  @override
  String settingsInterfaceFailed(String x) {
    return 'Networks could not be listed: $x';
  }

  @override
  String get settingsRanges => 'Custom ranges';

  @override
  String get settingsRangesHint =>
      'If you add ranges, only those are scanned. Example: 192.168.50.0/24';

  @override
  String get rangeNeedsCidr => 'Write the range like 192.168.1.0/24';

  @override
  String get rangeInvalid =>
      'The range is not valid or too wide (65536 addresses at most)';

  @override
  String get rangeExists => 'This range is already added';

  @override
  String get settingsWatch => 'Repeat scan';

  @override
  String get settingsWatchHint =>
      'While NetTara is open it scans again at intervals and shows what changed on the first screen. It stops when the app closes.';

  @override
  String get watchOff => 'Off';

  @override
  String watchMinutes(int n) {
    return '$n min';
  }

  @override
  String watchNext(String x) {
    return 'Next scan at $x';
  }

  @override
  String get settingsSpeed => 'Scan speed';

  @override
  String get settingsProbe => 'Address wait time';

  @override
  String get settingsProbeHint =>
      'A short wait is faster but can miss slow devices.';

  @override
  String get settingsPort => 'Port wait time';

  @override
  String get settingsPortHint => 'IP cameras often need longer.';

  @override
  String get settingsConcurrency => 'Addresses tried at once';

  @override
  String get settingsConcurrencyHint =>
      'A very high number can spoil the results.';

  @override
  String get settingsHostnames => 'Ask for device names';

  @override
  String get settingsHostnamesHint =>
      'Reads them from DNS and from Windows computers. Makes the scan a little longer.';

  @override
  String get settingsCommon => 'Scan common networks too';

  @override
  String get settingsCommonHint =>
      'Adds 12 common networks in Advanced and Extreme, more than 3000 addresses.';

  @override
  String get settingsIdentify => 'Device identification';

  @override
  String get settingsIdentifyToggle => 'Work out device type';

  @override
  String get settingsIdentifyHint =>
      'Reads how a device describes itself: camera, switch, printer.';

  @override
  String get settingsOnvif => 'Find cameras';

  @override
  String get settingsOnvifHint =>
      'ONVIF, plus the searches made by Hikvision and Dahua. Also finds cameras left on the wrong network.';

  @override
  String get settingsMdns => 'Find printers, TVs and routers by announcement';

  @override
  String get settingsMdnsHint =>
      'Asks over mDNS and UPnP: devices state their own name, type and model.';

  @override
  String get settingsLldp => 'Find the switch port with LLDP/CDP';

  @override
  String get settingsLldpHint =>
      'Learns which switch and port you are plugged into. Listens for about 45 seconds and needs Npcap on Windows.';

  @override
  String get settingsDesktopOnly => 'Computer only';

  @override
  String get settingsSnmp => 'Read the switch model and MAC list with SNMP';

  @override
  String get settingsSnmpHint =>
      'It can raise alarms on company networks. Read the warning first.';

  @override
  String get snmpDialogTitle => 'Turn on SNMP queries?';

  @override
  String get snmpDialogBody =>
      'Requests are sent to devices with the community name \"public\". Security software on company networks may treat this as an attempt at unauthorised access. Turn it on only where you may scan, and tell the customer first.';

  @override
  String get snmpDialogConfirm => 'Turn on SNMP';

  @override
  String get settingsData => 'Saved data';

  @override
  String dataSummary(int a, int b) {
    return 'Scans: $a, tracked devices: $b';
  }

  @override
  String dataOldest(String x) {
    return 'Oldest entry $x';
  }

  @override
  String dataReadFailed(String x) {
    return 'Saved data could not be read: $x';
  }

  @override
  String get dataDeleteOld => 'Delete entries older than 90 days';

  @override
  String dataDeletedOld(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n old scans deleted',
      one: '$n old scan deleted',
    );
    return '$_temp0';
  }

  @override
  String get dataDeleteAll => 'Delete all history';

  @override
  String get dataDeleteAllTitle => 'Delete all history?';

  @override
  String get dataDeleteAllBody =>
      'Scans, the address history of devices and your labels are deleted. This cannot be undone.';

  @override
  String get dataDeletedAll => 'All history deleted';

  @override
  String get deleteScan => 'Delete this scan';

  @override
  String get settingsAbout => 'About NetTara';

  @override
  String aboutVersion(String x) {
    return 'Version $x';
  }

  @override
  String get aboutEmail => 'Write an email';

  @override
  String get aboutWebsite => 'Website';

  @override
  String get aboutLicenses => 'Licences';

  @override
  String get emailCopied => 'Email address copied';

  @override
  String browserFailed(String x) {
    return 'The browser could not be opened. Address copied: $x';
  }

  @override
  String get reportTitle => 'Make a report';

  @override
  String get reportCustomer => 'Customer or place';

  @override
  String get reportCustomerHint => 'Shown at the top of the report';

  @override
  String get reportTechnician => 'Prepared by';

  @override
  String get formatPdf => 'PDF report';

  @override
  String get formatPdfHint =>
      'For handover, with the address panel and device list';

  @override
  String get formatCsv => 'CSV';

  @override
  String get formatCsvHint => 'Opens in Excel and Google Sheets';

  @override
  String get formatJson => 'JSON';

  @override
  String get formatJsonHint => 'For moving into another system';

  @override
  String get formatText => 'Text';

  @override
  String get formatTextHint => 'A plain summary to paste into a message';

  @override
  String reportSaved(String x) {
    return 'Report saved: $x';
  }

  @override
  String get reportReady => 'Report ready';

  @override
  String reportFailed(String x) {
    return 'The report could not be made: $x';
  }

  @override
  String get reportSubject => 'NetTara network report';

  @override
  String get reportHeading => 'Network report';

  @override
  String get reportDate => 'Date';

  @override
  String get reportNetwork => 'Network';

  @override
  String get reportMode => 'Scan';

  @override
  String get reportDevices => 'Devices';

  @override
  String get reportSurveillance => 'Cameras, recorders and switches';

  @override
  String get reportOther => 'Other devices';

  @override
  String get reportFindings => 'Security findings';

  @override
  String get reportNoFindings =>
      'No service needing attention was found on the ports checked.';

  @override
  String get reportPortsNotChecked => 'Ports were not checked in this scan.';

  @override
  String reportAddressPanel(String x) {
    return 'Address panel $x';
  }

  @override
  String get reportAddressPanelNote =>
      'Filled squares answered. Empty squares did not answer at the time of the scan.';

  @override
  String reportPage(int a, int b) {
    return 'Page $a of $b';
  }

  @override
  String get reportFooter => 'Made with NetTara';

  @override
  String get colStatus => 'Status';

  @override
  String get colLabel => 'Label';

  @override
  String get colArp => 'ARP type';

  @override
  String get colResponseMs => 'Response time (ms)';

  @override
  String get colRisk => 'Risk';

  @override
  String get classIpCamera => 'IP camera';

  @override
  String get classNvr => 'Recorder';

  @override
  String get classSwitch => 'Switch';

  @override
  String get classRouter => 'Router';

  @override
  String get classAccessPoint => 'Access point';

  @override
  String get classPrinter => 'Printer';

  @override
  String get classNas => 'Storage';

  @override
  String get classVoip => 'IP phone';

  @override
  String get classComputer => 'Computer';

  @override
  String get classMobile => 'Phone, tablet';

  @override
  String get classMedia => 'TV, media';

  @override
  String get classSmartHome => 'Smart home';

  @override
  String get classUps => 'UPS';

  @override
  String get classIndustrial => 'Industrial';

  @override
  String get classVm => 'Virtual machine';

  @override
  String get classUnknown => 'Unidentified';

  @override
  String countIpCamera(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n IP cameras',
      one: '$n IP camera',
    );
    return '$_temp0';
  }

  @override
  String countNvr(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n recorders',
      one: '$n recorder',
    );
    return '$_temp0';
  }

  @override
  String countSwitch(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n switches',
      one: '$n switch',
    );
    return '$_temp0';
  }

  @override
  String countRouter(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n routers',
      one: '$n router',
    );
    return '$_temp0';
  }

  @override
  String countAccessPoint(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n access points',
      one: '$n access point',
    );
    return '$_temp0';
  }

  @override
  String countPrinter(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n printers',
      one: '$n printer',
    );
    return '$_temp0';
  }

  @override
  String countNas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n storage devices',
      one: '$n storage device',
    );
    return '$_temp0';
  }

  @override
  String countVoip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n IP phones',
      one: '$n IP phone',
    );
    return '$_temp0';
  }

  @override
  String countComputer(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n computers',
      one: '$n computer',
    );
    return '$_temp0';
  }

  @override
  String countMobile(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n phones and tablets',
      one: '$n phone or tablet',
    );
    return '$_temp0';
  }

  @override
  String countMedia(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n TVs and media devices',
      one: '$n TV or media device',
    );
    return '$_temp0';
  }

  @override
  String countSmartHome(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n smart home devices',
      one: '$n smart home device',
    );
    return '$_temp0';
  }

  @override
  String countUps(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n UPS units',
      one: '$n UPS',
    );
    return '$_temp0';
  }

  @override
  String countIndustrial(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n industrial devices',
      one: '$n industrial device',
    );
    return '$_temp0';
  }

  @override
  String countVm(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n virtual machines',
      one: '$n virtual machine',
    );
    return '$_temp0';
  }

  @override
  String countUnknown(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n unidentified devices',
      one: '$n unidentified device',
    );
    return '$_temp0';
  }

  @override
  String get certaintyNone => 'Unclear';

  @override
  String get certaintyLow => 'Possible';

  @override
  String get certaintyMedium => 'Likely';

  @override
  String get certaintyHigh => 'Very likely';

  @override
  String get certaintyConfirmed => 'Confirmed';

  @override
  String get riskNone => 'No risk';

  @override
  String get riskLow => 'Low risk';

  @override
  String get riskMedium => 'Medium risk';

  @override
  String get riskHigh => 'High risk';

  @override
  String get capOther => 'Other';

  @override
  String get capRepeater => 'Repeater';

  @override
  String get capBridge => 'Switch';

  @override
  String get capAp => 'Access point';

  @override
  String get capRouter => 'Router';

  @override
  String get capPhone => 'Telephone';

  @override
  String get capDocsis => 'DOCSIS';

  @override
  String get capStation => 'End station';

  @override
  String get capHost => 'Host';

  @override
  String get port21 => 'Passwords travel unencrypted. Use SFTP if you can.';

  @override
  String get port22 =>
      'Encrypted management access. Use keys instead of passwords.';

  @override
  String get port23 =>
      'Everything travels unencrypted. Turn it off and use SSH.';

  @override
  String get port80 =>
      'The web page is not encrypted. The camera password may travel as plain text.';

  @override
  String get port139 => 'Old file sharing, usually not needed.';

  @override
  String get port445 =>
      'The port ransomware uses most. Keep it closed to the outside.';

  @override
  String get port554 =>
      'The camera stream. Without a password anyone can watch.';

  @override
  String get port1883 => 'Unencrypted IoT messages.';

  @override
  String get port3389 => 'Remote desktop. A main target for password guessing.';

  @override
  String get port8899 =>
      'Camera management. The factory password is often left in place.';

  @override
  String get port9100 => 'Direct printing, asks for no password.';

  @override
  String get camerasTitle => 'Cameras';

  @override
  String camerasAllOk(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cameras and recorders in place',
      one: '$n camera or recorder in place',
    );
    return '$_temp0';
  }

  @override
  String camerasMissing(int n) {
    return '$n missing';
  }

  @override
  String camerasWrongNetwork(int n) {
    return '$n on the wrong network';
  }

  @override
  String camerasShared(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n address conflicts',
      one: '$n address conflict',
    );
    return '$_temp0';
  }

  @override
  String camerasSilent(int n) {
    return '$n not answering';
  }

  @override
  String get cameraGroupMissing => 'Missing';

  @override
  String get cameraGroupWrong => 'On the wrong network';

  @override
  String get cameraGroupShared => 'Sharing an address';

  @override
  String get cameraGroupSilent => 'Not answering';

  @override
  String get cameraGroupMoved => 'Address changed';

  @override
  String get cameraGroupOk => 'In place';

  @override
  String cameraMissingHint(String date) {
    return 'Last seen at this address on $date. Check its power, its cable and the switch port it is plugged into.';
  }

  @override
  String cameraWrongHint(String address) {
    return 'It is on the cable but its address does not belong to this network, so a recorder may not reach it. To open its web page, give your computer the temporary address $address.';
  }

  @override
  String cameraSharedHint(String address, String names) {
    return 'Several devices use $address: $names. They cannot work together. Leave one plugged in, unplug the rest, change its address, then plug in the next one.';
  }

  @override
  String get cameraSilentHint =>
      'It left a trace on the network but answered nothing. It may have just been unplugged or may be frozen. Power it off and on, then scan again.';

  @override
  String cameraMovedHint(String address) {
    return 'Its previous address was $address. If the recorder still has the old one, there is no picture.';
  }

  @override
  String get cameraRemove => 'Remove from the list';

  @override
  String cameraRemoved(String name) {
    return '$name is no longer listed as missing';
  }

  @override
  String get undo => 'Undo';

  @override
  String get camerasNone => 'No camera turned up in this scan';

  @override
  String get camerasNoScan => 'Scan the network first to see the cameras';

  @override
  String get camerasFirstScan =>
      'This is the first record of this network. From the next scan on, a camera that disappears is listed here with its last address and date.';

  @override
  String get camerasTipsTitle => 'If the camera you look for never shows up';

  @override
  String get camerasTipPower =>
      'Check its light and the light of its switch port. No program can find a camera without power or a cable.';

  @override
  String get camerasTipSameSwitch =>
      'Connect to the same switch as the camera. Guest Wi-Fi and a separate VLAN hide cameras.';

  @override
  String get camerasTipDirect =>
      'Connect the camera alone to your computer with a cable and scan again. A PoE camera also needs its own power.';

  @override
  String get changeAddress => 'Change its address';

  @override
  String get changeAddressTitle => 'Camera address';

  @override
  String changeAddressNow(String address) {
    return 'Its address now is $address';
  }

  @override
  String get changeAddressNew => 'New address';

  @override
  String get changeAddressNewHint =>
      'A free address is suggested. Keep it out of the range your router hands out by itself.';

  @override
  String get changeAddressGateway => 'Gateway (router)';

  @override
  String changeAddressMask(String mask) {
    return 'Subnet mask $mask';
  }

  @override
  String get changeAddressLogin => 'Camera sign-in';

  @override
  String get changeAddressUser => 'User name';

  @override
  String get cameraCodeLabel => 'Password';

  @override
  String get cameraCodeHint =>
      'It is not stored, only sent to the camera for this job. Cameras lock after a few wrong tries, so type it carefully.';

  @override
  String get show => 'Show';

  @override
  String get hide => 'Hide';

  @override
  String changeAddressBorrow(String address) {
    return 'The camera has an address from another network. Windows will ask for administrator permission once: your computer gets $address for a short while, and it is removed when the job is done.';
  }

  @override
  String changeAddressNoRoute(String address) {
    return 'The camera has an address from another network and cannot be reached from here. Do this with NetTara on Windows, or give this device the address $address in its network settings and try again.';
  }

  @override
  String changeAddressAskTitle(String from, String to) {
    return 'Change $from to $to?';
  }

  @override
  String get changeAddressAskBody =>
      'The camera picture stops for a short while. You also need to enter the new address in the recorder.';

  @override
  String get changeAddressGo => 'Change';

  @override
  String get stepChecking => 'Checking that the new address is free';

  @override
  String get stepBorrowing => 'Giving your computer a temporary address';

  @override
  String get stepSigningIn => 'Signing in to the camera';

  @override
  String get stepWriting => 'Writing the new address';

  @override
  String get stepFinding =>
      'Looking for the camera at its new address, this can take a minute or two';

  @override
  String changeAddressDone(String address) {
    return 'The camera is now at $address';
  }

  @override
  String get changeAddressDoneHint =>
      'Enter this address in the recorder too, otherwise there is no picture.';

  @override
  String get changeAddressUnseen =>
      'The address was written but the camera has not shown up yet';

  @override
  String changeAddressUnseenHint(String address) {
    return 'The camera may be restarting. Scan again in a minute or two; it should show up at $address.';
  }

  @override
  String problemInvalid(String address) {
    return 'Enter an address that works on this network, for example $address';
  }

  @override
  String get problemGateway =>
      'The gateway must be on the same network as the new address';

  @override
  String get problemSame => 'The camera already has this address';

  @override
  String get problemTaken => 'Another device had this address in the last scan';

  @override
  String get cameraErrorUnreachable =>
      'Could not connect to the camera. Check its power and cable, then try again. Nothing was changed.';

  @override
  String get cameraErrorPassword =>
      'The camera did not accept the user name or password. Nothing was changed. After a few wrong tries it locks for a while.';

  @override
  String get cameraErrorForbidden =>
      'This user may not change settings. Sign in with an administrator account.';

  @override
  String get cameraErrorUnsupported =>
      'NetTara cannot change the address of this camera. Use its web page or its maker\'s program. A new camera that has never been given a password looks like this too.';

  @override
  String cameraErrorRejected(String detail) {
    return 'The camera did not accept the new address ($detail).';
  }

  @override
  String get cameraErrorOther =>
      'Another device answered at this address, so nothing was changed. Unplug the other device that shares it and try again.';

  @override
  String cameraErrorTaken(String address) {
    return 'Another device uses $address. Pick another address.';
  }

  @override
  String get cameraErrorPermission =>
      'Administrator permission was not given. Nothing was changed.';

  @override
  String get cameraErrorTemporary =>
      'Your computer could not get the temporary address. Nothing was changed. Another device may be using it.';

  @override
  String get changeAddressShared =>
      'Several devices use this address, so there is no telling which one would be changed. Leave one plugged in, unplug the others and scan again.';
}
