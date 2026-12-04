import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/garage_viewmodel.dart';
import '../widgets/state_placeholders.dart';
import '../widgets/vehicle_card.dart';
import 'vehicle_detail_view.dart';

class GarageView extends StatelessWidget {
  final VoidCallback onNavigateToExplore;

  const GarageView({
    super.key,
    required this.onNavigateToExplore,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final garageVm = context.watch<GarageViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('MY GARAGE // SAVED'),
        actions: [
          if (garageVm.count > 0)
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Chip(
                label: Text('${garageVm.count} VEHICLES'),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: _buildBody(context, theme, garageVm),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    GarageViewModel garageVm,
  ) {
    if (garageVm.isLoading) {
      return const LoadingStateView(message: 'Loading Saved Garage...');
    }

    if (garageVm.isEmpty) {
      return EmptyStateView(
        icon: Icons.garage_outlined,
        title: 'Your Garage is Empty',
        subtitle:
            'Swipe right on any vehicle card in Explore, or double-tap a vehicle spec sheet to save it here.',
        actionLabel: 'Explore Vehicles',
        onAction: onNavigateToExplore,
      );
    }

    final vehicles = garageVm.savedVehicles;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: vehicles.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Text(
            'SWIPE LEFT ON ANY CARD TO REMOVE FROM GARAGE',
            style: theme.textTheme.labelSmall?.copyWith(
              letterSpacing: 1.0,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          );
        }

        final vehicle = vehicles[index - 1];
        return VehicleCard(
          vehicle: vehicle,
          isSaved: true,
          enableSwipeToRemove: true,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VehicleDetailView(vehicle: vehicle),
              ),
            );
          },
          onToggleSave: () => garageVm.removeVehicleById(vehicle.id),
          onRemove: () async {
            await garageVm.removeVehicleById(vehicle.id);
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text('Removed ${vehicle.displayTitle}'),
                  behavior: SnackBarBehavior.floating,
                  action: SnackBarAction(
                    label: 'UNDO',
                    onPressed: () => garageVm.undoLastRemove(),
                  ),
                ),
              );
          },
        );
      },
    );
  }
}