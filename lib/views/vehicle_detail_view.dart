import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/vehicle_spec.dart';
import '../viewmodels/garage_viewmodel.dart';
import '../widgets/animated_spec_gauge.dart';
import 'dart:async';

class VehicleDetailView extends StatefulWidget {
  final VehicleSpec vehicle;

  const VehicleDetailView({
    super.key,
    required this.vehicle,
  });

  @override
  State<VehicleDetailView> createState() => _VehicleDetailViewState();
}

class _VehicleDetailViewState extends State<VehicleDetailView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;
  bool _showDoubleTapOverlay = false;
  Timer? _overlayTimer;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _pulseScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.7, end: 1.25), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.25, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void dispose() {
    _overlayTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _handleDoubleTapSave(GarageViewModel garageVm) async {
    final nowSaved = await garageVm.toggleSave(widget.vehicle);
    if (!mounted) return;

    setState(() => _showDoubleTapOverlay = true);
    _pulseController.forward(from: 0.0).then((_) {
      if (mounted) {
        _overlayTimer?.cancel();
        _overlayTimer = Timer(const Duration(milliseconds: 350), () {
          if (mounted) setState(() => _showDoubleTapOverlay = false);
        });
      }
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            nowSaved
                ? 'Added ${widget.vehicle.displayTitle} to Garage'
                : 'Removed ${widget.vehicle.displayTitle} from Garage',
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final garageVm = context.watch<GarageViewModel>();
    final isSaved = garageVm.isSaved(widget.vehicle.id);

    final vehicle = widget.vehicle;
    final displacement = vehicle.numericDisplacement;
    final cylinders = vehicle.numericCylinders;
    final double? displacementProgress =
        displacement == null ? null : (displacement / 6.5).clamp(0.15, 1.0);
    final double? cylinderProgress =
        cylinders == null ? null : (cylinders / 12.0).clamp(0.2, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.vehicle.make.toUpperCase()),
        actions: [
          IconButton(
            tooltip: isSaved ? 'Remove from Garage' : 'Save to Garage',
            onPressed: () => _handleDoubleTapSave(garageVm),
            icon: Icon(
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: isSaved ? theme.colorScheme.primary : null,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GestureDetector(
                  onDoubleTap: () => _handleDoubleTapSave(garageVm),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              theme.colorScheme.surface,
                              theme.colorScheme.primary.withValues(alpha: 0.14),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: theme.colorScheme.primary.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Hero(
                                  tag: 'vehicle_badge_${widget.vehicle.id}',
                                  child: Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Icon(
                                      Icons.directions_car_filled_rounded,
                                      color: theme.colorScheme.onPrimary,
                                      size: 36,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${widget.vehicle.year} • ${widget.vehicle.make.toUpperCase()}',
                                        style: theme.textTheme.labelLarge?.copyWith(
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        widget.vehicle.model,
                                        style: theme.textTheme.headlineMedium,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                Icon(
                                  Icons.touch_app_rounded,
                                  size: 16,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Tip: Double-tap this spec card to toggle Garage bookmark',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (_showDoubleTapOverlay)
                        ScaleTransition(
                          scale: _pulseScale,
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isSaved
                                  ? Icons.bookmark_added_rounded
                                  : Icons.bookmark_remove_rounded,
                              size: 46,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                if (!vehicle.hasDetailedSpecs)
                  const _BasicListingNotice()
                else ...[
                Text(
                  'POWERTRAIN TELEMETRY',
                  style: theme.textTheme.labelLarge?.copyWith(
                    letterSpacing: 1.2,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),

                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 520;
                    final gauge1 = AnimatedSpecGauge(
                      label: 'Engine Displacement',
                      valueText: vehicle.displacementLabel,
                      progress: displacementProgress,
                      icon: Icons.speed_rounded,
                    );
                    final gauge2 = AnimatedSpecGauge(
                      label: 'Cylinder Configuration',
                      valueText: vehicle.cylindersLabel,
                      progress: cylinderProgress,
                      icon: Icons.settings_input_component_rounded,
                      accentColor: theme.colorScheme.secondary,
                    );

                    if (isWide) {
                      return Row(
                        children: [
                          Expanded(child: gauge1),
                          const SizedBox(width: 14),
                          Expanded(child: gauge2),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        gauge1,
                        const SizedBox(height: 12),
                        gauge2,
                      ],
                    );
                  },
                ),

                const SizedBox(height: 24),
                Text(
                  'ARCHITECTURE & CHASSIS SPECS',
                  style: theme.textTheme.labelLarge?.copyWith(
                    letterSpacing: 1.2,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    child: Column(
                      children: [
                        if (widget.vehicle.vin.isNotEmpty) ...[
                          _SpecDetailRow(label: 'VIN Chassis Code', value: widget.vehicle.vin),
                          const Divider(height: 1),
                        ],
                        _SpecDetailRow(label: 'Body Architecture', value: widget.vehicle.bodyClass),
                        const Divider(height: 1),
                        _SpecDetailRow(label: 'Drivetrain Layout', value: widget.vehicle.driveType),
                        const Divider(height: 1),
                        _SpecDetailRow(label: 'Transmission', value: widget.vehicle.transmissionStyle),
                        const Divider(height: 1),
                        _SpecDetailRow(label: 'Primary Fuel Type', value: widget.vehicle.fuelType),
                        const Divider(height: 1),
                        _SpecDetailRow(label: 'Assembly Country', value: widget.vehicle.plantCountry),
                        const Divider(height: 1),
                        _SpecDetailRow(label: 'Manufacturer', value: widget.vehicle.manufacturer),
                      ],
                    ),
                  ),
                ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _SpecDetailRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

//Shown for vehicles from the model list.
class _BasicListingNotice extends StatelessWidget {
  const _BasicListingNotice();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, color: theme.colorScheme.secondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Basic listing', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    "NHTSA's model list only includes make, model and year. "
                    'Use the VIN Decoder on the Explore tab to see engine, '
                    'drivetrain and chassis specifications.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}