import 'package:flutter/material.dart';

class NetworkObservationEmptyState extends StatelessWidget {
  const NetworkObservationEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildIcon(),
          const SizedBox(height: 16),
          _buildTitle(),
          const SizedBox(height: 8),
          _buildSubtitle(),
        ],
      ),
    );
  }

  Widget _buildIcon() {
    return Icon(Icons.history_rounded, size: 64, color: Colors.grey.shade400);
  }

  Widget _buildTitle() {
    return const Text(
      'Henüz gözlem verisi yok',
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: Colors.grey,
      ),
    );
  }

  Widget _buildSubtitle() {
    return const Text(
      'Ağ taraması yaparak veri toplamaya başlayın',
      style: TextStyle(fontSize: 14, color: Colors.grey),
      textAlign: TextAlign.center,
    );
  }
}
