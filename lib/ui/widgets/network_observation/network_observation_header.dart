import 'package:flutter/material.dart';

class NetworkObservationHeader extends StatelessWidget
    implements PreferredSizeWidget {
  const NetworkObservationHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('Ağ Gözlemi'),
      centerTitle: true,
      elevation: 0,
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
          ),
        ),
      ),
      foregroundColor: Colors.white,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
