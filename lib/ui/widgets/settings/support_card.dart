import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../common/app_colors.dart';
import '../../common/app_styles.dart';
import '../../common/common_widgets.dart';

class SupportCard extends StatelessWidget {
  final bool isDark;

  const SupportCard({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonWidgets.sectionHeader(
          title: 'Destek & İletişim',
          icon: Icons.support_agent_rounded,
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        CommonWidgets.modernCard(
          isDark: isDark,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _buildContactCard(
                context,
                title: 'E-posta Desteği',
                subtitle: 'Teknik destek için bizimle iletişime geçin',
                icon: Icons.email_rounded,
                color: AppColors.primary,
                onTap: () => _copyEmail(context),
              ),
              const SizedBox(height: 12),
              _buildContactCard(
                context,
                title: 'Web Sitesi',
                subtitle: 'Daha fazla bilgi ve güncellemeler için',
                icon: Icons.language_rounded,
                color: AppColors.emerald,
                onTap: () => _launchWebsite(),
              ),
              const SizedBox(height: 12),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.purple.withOpacity(0.1),
                      AppColors.primary.withOpacity(0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.purple.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: AppStyles.iconContainer(AppColors.purple),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'NetTara\'yı Beğendiniz mi?',
                            style: AppStyles.cardTitle(isDark),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Geri bildirimleriniz bizim için çok değerli!',
                            style: AppStyles.cardSubtitle(isDark),
                          ),
                        ],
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

  Widget _buildContactCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.2), width: 1),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: AppStyles.iconContainer(color),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppStyles.cardTitle(isDark)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppStyles.cardSubtitle(isDark)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: color, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  void _copyEmail(BuildContext context) {
    const email = 'mehmetkuru0777@gmail.com';
    Clipboard.setData(const ClipboardData(text: email));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            const Text(
              'E-posta adresi panoya kopyalandı!',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
          ],
        ),
        backgroundColor: AppColors.emerald,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _launchWebsite() async {
    final Uri url = Uri.parse('https://www.yildizguvenlik.com.tr');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }
}
