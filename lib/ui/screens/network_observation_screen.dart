import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../models/ip_history_model.dart';
import '../../providers/providers.dart';
import '../widgets/network_observation/network_observation_header.dart';
import '../widgets/network_observation/network_observation_info_card.dart';
import '../widgets/network_observation/network_observation_empty_state.dart';
import '../widgets/network_observation/network_observation_loading_error.dart';
import '../widgets/network_observation/network_device_history_card.dart';

class NetworkObservationScreen extends ConsumerWidget {
  const NetworkObservationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ipHistoryAsync = ref.watch(ipHistoryProvider);
    final DateFormat formatter = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      appBar: const NetworkObservationHeader(),
      body: Column(
        children: [
          const NetworkObservationInfoCard(),
          Expanded(
            child: ipHistoryAsync.when(
              loading: () => NetworkObservationLoadingError.loading(),
              error: (err, stack) => NetworkObservationLoadingError.error(err),
              data: (history) => _buildContent(history, formatter),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(List<IpHistory> history, DateFormat formatter) {
    if (history.isEmpty) {
      return const NetworkObservationEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      itemCount: history.length,
      itemBuilder: (context, index) {
        final deviceHistory = history[index];
        return NetworkDeviceHistoryCard(
          deviceHistory: deviceHistory,
          formatter: formatter,
        );
      },
    );
  }
}
