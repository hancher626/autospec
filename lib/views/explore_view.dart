import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/vehicle_spec.dart';
import '../viewmodels/explore_viewmodel.dart';
import '../viewmodels/garage_viewmodel.dart';
import '../widgets/state_placeholders.dart';
import '../widgets/vehicle_card.dart';
import 'vehicle_detail_view.dart';

class ExploreView extends StatefulWidget {
  const ExploreView({super.key});

  @override
  State<ExploreView> createState() => _ExploreViewState();
}

class _ExploreViewState extends State<ExploreView> {
  late final TextEditingController _makeController;
  late final TextEditingController _vinController;

  @override
  void initState() {
    super.initState();
    final exploreVm = context.read<ExploreViewModel>();
    _makeController = TextEditingController(text: exploreVm.selectedMake);
    _vinController = TextEditingController();

    // 首次进入自动加载默认品牌车型列表
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (exploreVm.state == ExploreViewState.initial) {
        exploreVm.searchModels();
      }
    });
  }

  @override
  void dispose() {
    _makeController.dispose();
    _vinController.dispose();
    super.dispose();
  }

  void _openDetail(BuildContext context, VehicleSpec spec) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VehicleDetailView(vehicle: spec),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final exploreVm = context.watch<ExploreViewModel>();
    final garageVm = context.watch<GarageViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('AUTOSPEC // EXPLORE'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Chip(
              avatar: Icon(
                Icons.cloud_done_outlined,
                size: 16,
                color: theme.colorScheme.secondary,
              ),
              label: const Text('NHTSA LIVE'),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            children: [
              // 搜索控制面板
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<SearchMode>(
                          segments: const [
                            ButtonSegment<SearchMode>(
                              value: SearchMode.byMakeAndYear,
                              icon: Icon(Icons.directions_car_outlined),
                              label: Text('Make & Year'),
                            ),
                            ButtonSegment<SearchMode>(
                              value: SearchMode.byVin,
                              icon: Icon(Icons.qr_code_scanner_rounded),
                              label: Text('17-Digit VIN Decoder'),
                            ),
                          ],
                          selected: {exploreVm.searchMode},
                          onSelectionChanged: (selected) {
                            exploreVm.setSearchMode(selected.first);
                          },
                        ),
                        const SizedBox(height: 14),
                        if (exploreVm.searchMode == SearchMode.byMakeAndYear)
                          _buildMakeAndYearControls(context, exploreVm)
                        else
                          _buildVinControls(context, exploreVm),
                      ],
                    ),
                  ),
                ),
              ),

              Expanded(
                child: _buildBodyByState(context, exploreVm, garageVm),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMakeAndYearControls(
    BuildContext context,
    ExploreViewModel exploreVm,
  ) {
    final years = List<int>.generate(15, (i) => 2026 - i);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _makeController,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  labelText: 'Manufacturer',
                  hintText: 'e.g., Porsche, BMW, Ferrari',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
                onSubmitted: (val) => exploreVm.searchModels(make: val),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<int>(
                initialValue: exploreVm.selectedYear,
                decoration: const InputDecoration(labelText: 'Year'),
                items: years
                    .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    exploreVm.searchModels(
                      make: _makeController.text,
                      year: val,
                    );
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              onPressed: () => exploreVm.searchModels(make: _makeController.text),
              child: const Text('Query'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ExploreViewModel.featuredMakes.map((make) {
              final isSelected =
                  exploreVm.selectedMake.toLowerCase() == make.toLowerCase();
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: FilterChip(
                  label: Text(make),
                  selected: isSelected,
                  onSelected: (_) {
                    _makeController.text = make;
                    exploreVm.searchModels(make: make);
                  },
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildVinControls(
    BuildContext context,
    ExploreViewModel exploreVm,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _vinController,
                textCapitalization: TextCapitalization.characters,
                maxLength: 17,
                decoration: const InputDecoration(
                  counterText: '',
                  labelText: 'Vehicle Identification Number (VIN)',
                  hintText: 'Enter 17-character VIN...',
                  prefixIcon: Icon(Icons.tag_rounded),
                ),
                onSubmitted: (val) => exploreVm.decodeVinCode(val),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              onPressed: () => exploreVm.decodeVinCode(_vinController.text),
              child: const Text('Decode'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ExploreViewModel.sampleVins.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ActionChip(
                  avatar: const Icon(Icons.bolt_rounded, size: 16),
                  label: Text('Sample: ${entry.key}'),
                  onPressed: () {
                    _vinController.text = entry.value;
                    exploreVm.decodeVinCode(entry.value);
                  },
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildBodyByState(
    BuildContext context,
    ExploreViewModel exploreVm,
    GarageViewModel garageVm,
  ) {
    switch (exploreVm.state) {
      case ExploreViewState.initial:
      case ExploreViewState.loading:
        return const LoadingStateView();

      case ExploreViewState.error:
        return ErrorStateView(
          errorMessage: exploreVm.errorMessage,
          onRetry: () => exploreVm.retryLastQuery(),
        );

      case ExploreViewState.empty:
        return EmptyStateView(
          icon: Icons.search_off_rounded,
          title: 'No Models Found',
          subtitle:
              'No production models matched "${exploreVm.selectedMake}" for ${exploreVm.selectedYear}. Try another brand or model year.',
          actionLabel: 'Reset to Porsche 2024',
          onAction: () {
            _makeController.text = 'Porsche';
            exploreVm.searchModels(make: 'Porsche', year: 2024);
          },
        );

      case ExploreViewState.loaded:
        if (exploreVm.searchMode == SearchMode.byVin &&
            exploreVm.decodedVinSpec != null) {
          final spec = exploreVm.decodedVinSpec!;
          final isSaved = garageVm.isSaved(spec.id);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'DECODED CHASSIS SPECIFICATION (SWIPE RIGHT TO SAVE)',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.0,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
              VehicleCard(
                vehicle: spec,
                isSaved: isSaved,
                onTap: () => _openDetail(context, spec),
                onToggleSave: () => garageVm.toggleSave(spec),
              ),
            ],
          );
        }

        final models = exploreVm.models;
        return RefreshIndicator(
          onRefresh: () => exploreVm.searchModels(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: models.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Text(
                  '${models.length} MODELS FOUND • SWIPE RIGHT TO SAVE TO GARAGE',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.0,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                );
              }
              final item = models[index - 1];
              final spec = VehicleSpec.fromModelItem(item);
              final isSaved = garageVm.isSaved(spec.id);

              return VehicleCard(
                vehicle: spec,
                isSaved: isSaved,
                onTap: () => _openDetail(context, spec),
                onToggleSave: () async {
                  final saved = await garageVm.toggleSave(spec);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          saved
                              ? 'Saved ${spec.displayTitle} to Garage'
                              : 'Removed ${spec.displayTitle} from Garage',
                        ),
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                },
              );
            },
          ),
        );
    }
  }
}