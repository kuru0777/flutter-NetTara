import 'package:flutter/material.dart';
import '../../../services/settings_service.dart';
import '../../common/app_colors.dart';
import '../../common/app_styles.dart';
import '../../common/common_widgets.dart';

class TimeoutSliderCard extends StatefulWidget {
  final SettingsService settingsService;
  final bool isDark;

  const TimeoutSliderCard({
    super.key,
    required this.settingsService,
    required this.isDark,
  });

  @override
  State<TimeoutSliderCard> createState() => _TimeoutSliderCardState();
}

class _TimeoutSliderCardState extends State<TimeoutSliderCard> {
  late double _currentTimeout;
  static const double _minTimeout = 500.0;
  static const double _maxTimeout = 5000.0;

  @override
  void initState() {
    super.initState();
    final savedTimeout = widget.settingsService.getPingTimeout().toDouble();
    _currentTimeout = savedTimeout < _minTimeout ? _minTimeout : savedTimeout;

    // Eğer kaydedilen değer minimum değerden küçükse, güncelle
    if (savedTimeout < _minTimeout) {
      widget.settingsService.setPingTimeout(_currentTimeout.toInt());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonWidgets.sectionHeader(
          title: 'Ağ Tarama Ayarları',
          icon: Icons.network_check_rounded,
          isDark: widget.isDark,
        ),
        const SizedBox(height: 12),
        CommonWidgets.modernCard(
          isDark: widget.isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: AppStyles.iconContainer(AppColors.cyan),
                    child: const Icon(
                      Icons.timer_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ping Timeout',
                          style: AppStyles.cardTitle(widget.isDark),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ağ tarama zaman aşımı süresi',
                          style: AppStyles.cardSubtitle(widget.isDark),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_currentTimeout.toInt()}ms',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color:
                      widget.isDark
                          ? AppColors.primary.withOpacity(0.1)
                          : AppColors.primary.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '500ms',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          'Hızlı',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          'Dengeli',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          'Güvenli',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          '5000ms',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.primary,
                        inactiveTrackColor: AppColors.primary.withOpacity(0.3),
                        thumbColor: AppColors.primary,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 12,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 20,
                        ),
                        trackHeight: 6,
                        valueIndicatorColor: AppColors.primary,
                        valueIndicatorTextStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: Slider(
                        value: _currentTimeout.clamp(_minTimeout, _maxTimeout),
                        min: _minTimeout,
                        max: _maxTimeout,
                        divisions: 18,
                        label: '${_currentTimeout.toInt()}ms',
                        onChanged: (value) {
                          setState(() {
                            _currentTimeout = value;
                          });
                        },
                        onChangeEnd: (value) {
                          widget.settingsService.setPingTimeout(value.toInt());
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color:
                      widget.isDark
                          ? AppColors.amber.withOpacity(0.1)
                          : AppColors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.amber.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.amber,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Düşük değerler daha hızlı tarama sağlar ancak bazı cihazları kaçırabilir.',
                        style: TextStyle(
                          color: AppColors.amber,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
