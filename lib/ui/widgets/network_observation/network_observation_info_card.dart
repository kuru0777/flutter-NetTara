import 'package:flutter/material.dart';

class NetworkObservationInfoCard extends StatelessWidget {
  const NetworkObservationInfoCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16.0),
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.blue.shade50, Colors.indigo.shade50],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.shade100.withValues(alpha: 0.5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [_buildIcon(), const SizedBox(width: 16), _buildContent()],
      ),
    );
  }

  Widget _buildIcon() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade100,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(
        Icons.info_outline_rounded,
        color: Colors.blue.shade700,
        size: 24,
      ),
    );
  }

  Widget _buildContent() {
    return const Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ağ Gözlemi Nasıl Çalışır?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E40AF),
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Bu özellik, zaman içindeki tarama sonuçlarını karşılaştırarak cihazların IP adreslerindeki değişiklikleri izler. Birden fazla IP adresiyle görülen cihazlar "Dinamik", tek IP adresiyle görülenler "Statik" olarak işaretlenir.',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }
}
