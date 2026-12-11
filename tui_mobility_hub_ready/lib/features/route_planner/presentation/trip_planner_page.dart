import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../destinations/data/cities_repository.dart';
import '../../destinations/domain/city.dart';
import '../data/connections_repository.dart';
import '../domain/find_cheapest_route.dart';
import '../domain/flight_connection.dart';

class TripPlannerPage extends ConsumerStatefulWidget {
  const TripPlannerPage({super.key});
  @override
  ConsumerState<TripPlannerPage> createState() => _TripPlannerPageState();
}

class _TripPlannerPageState extends ConsumerState<TripPlannerPage> {
  String? departure;
  String? destination;
  Color _previewColor = AppColors.canvas;

  Color _cityPreviewColor(String cityName) {
    switch (cityName.toLowerCase()) {
      case 'cape town':
        return const Color(0xFFEDE5FA);
      case 'london':
        return const Color(0xFFE7EDF8);
      case 'los angeles':
        return const Color(0xFFFFEEDB);
      case 'new york':
        return const Color(0xFFFFF1D6);
      case 'porto':
        return const Color(0xFFE1F3EF);
      case 'sydney':
        return const Color(0xFFE2F3FA);
      case 'tokyo':
        return const Color(0xFFF8E5EF);
      default:
        return const Color(0xFFE8EFF5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final citiesAsync = ref.watch(citiesProvider);
    final connectionsAsync = ref.watch(connectionsProvider);
    final initialPreviewColor = citiesAsync.value?.isNotEmpty == true
        ? _cityPreviewColor(citiesAsync.value!.first.name)
        : _previewColor;
    final statusColor = _previewColor == AppColors.canvas
        ? initialPreviewColor
        : _previewColor;

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: statusColor),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOut,
      builder: (context, animatedColor, child) {
        final topColor = animatedColor ?? statusColor;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: topColor,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemNavigationBarColor: Colors.white,
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
          child: Scaffold(
            backgroundColor: topColor,
            body: SafeArea(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(citiesProvider);
                  ref.invalidate(connectionsProvider);
                  await Future.wait([
                    ref.read(citiesProvider.future),
                    ref.read(connectionsProvider.future),
                  ]);
                },
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
                      sliver: SliverToBoxAdapter(child: _header()),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      sliver: SliverToBoxAdapter(child: _sectionTitle()),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 270,
                        child: citiesAsync.when(
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (e, _) => _inlineError(
                            'Could not load destinations',
                            () => ref.invalidate(citiesProvider),
                          ),
                          data: (cities) => _DestinationCarousel(
                            cities: cities,
                            selected: destination,
                            onPreview: (city) => setState(
                              () =>
                                  _previewColor = _cityPreviewColor(city.name),
                            ),
                            onSelect: (city) =>
                                setState(() => destination = city),
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(22, 12, 22, 10),
                      sliver: SliverToBoxAdapter(
                        child: _searchCard(
                          citiesAsync.value ?? const [],
                          connectionsAsync.value ?? const [],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
                      sliver: SliverToBoxAdapter(
                        child: connectionsAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.all(30),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                          error: (e, _) => _inlineError(
                            'Unable to load flight connections',
                            () => ref.invalidate(connectionsProvider),
                          ),
                          data: (connections) => _routeResult(connections),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header() => Row(
    children: [
      Container(
        height: 46,
        width: 46,
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Icon(Icons.travel_explore, color: Colors.white),
      ),
      const SizedBox(width: 12),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TUI MOBILITY HUB',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.7,
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Discover new places',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
      IconButton(
        onPressed: () {
          ref.invalidate(citiesProvider);
          ref.invalidate(connectionsProvider);
        },
        icon: const Icon(Icons.refresh_rounded),
      ),
    ],
  );

  Widget _sectionTitle() => const Padding(
    padding: EdgeInsets.only(top: 14, bottom: 12),
    child: Row(
      children: [
        Icon(Icons.explore_outlined, color: AppColors.teal),
        SizedBox(width: 9),
        Text(
          'Explore destinations',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
      ],
    ),
  );

  Widget _searchCard(List<City> cities, List<FlightConnection> connections) {
    final names = <String>{
      ...cities.map((e) => e.name),
      ...connections.expand((e) => [e.from, e.to]),
    }.toList()..sort();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .06),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Plan your journey',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          _cityField(
            'Departure city',
            departure,
            names,
            Icons.flight_takeoff,
            (v) => setState(() => departure = v),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() {
                final old = departure;
                departure = destination;
                destination = old;
              }),
              icon: const Icon(Icons.swap_vert_rounded),
              label: const Text('Swap cities'),
            ),
          ),
          _cityField(
            'Destination city',
            destination,
            names,
            Icons.location_on_outlined,
            (v) => setState(() => destination = v),
          ),
        ],
      ),
    );
  }

  Widget _cityField(
    String label,
    String? value,
    List<String> names,
    IconData icon,
    ValueChanged<String?> onChanged,
  ) {
    return Autocomplete<String>(
      key: ValueKey('$label-${value ?? ''}'),
      initialValue: TextEditingValue(text: value ?? ''),
      optionsBuilder: (text) =>
          names.where((c) => c.toLowerCase().contains(text.text.toLowerCase())),
      onSelected: onChanged,
      fieldViewBuilder: (context, controller, focus, submit) => TextField(
        controller: controller,
        focusNode: focus,
        onChanged: (v) => onChanged(
          names
              .where((c) => c.toLowerCase() == v.trim().toLowerCase())
              .firstOrNull,
        ),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    controller.clear();
                    onChanged(null);
                  },
                  icon: const Icon(Icons.close),
                ),
        ),
      ),
    );
  }

  Widget _routeResult(List<FlightConnection> connections) {
    if (departure == null || destination == null) {
      return const _Hint(
        icon: Icons.route_outlined,
        title: 'Your journey starts here',
        message:
            'Choose a departure and destination to discover the best-value route.',
      );
    }
    if (departure == destination) {
      return const _Hint(
        icon: Icons.info_outline,
        title: 'Choose two different cities',
        message: 'Departure and destination must be different.',
      );
    }
    const finder = FindCheapestRoute();
    final route = finder(
      connections: connections,
      departure: departure!,
      destination: destination!,
    );
    if (route == null) {
      return const _Hint(
        icon: Icons.travel_explore,
        title: 'No route found',
        message:
            'There are no available direct or connecting flights between these cities.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.navy, AppColors.blue],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BEST VALUE JOURNEY',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Cheapest route',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '€${route.totalPrice.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '${route.legs.length} flight leg${route.legs.length == 1 ? '' : 's'}  ·  ${route.stops} stop${route.stops == 1 ? '' : 's'}',
          style: const TextStyle(
            color: AppColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        ...route.legs.asMap().entries.map(
          (entry) => _LegTile(index: entry.key + 1, leg: entry.value),
        ),
        const SizedBox(height: 12),
        _RouteMap(route: route),
      ],
    );
  }

  Widget _inlineError(String message, VoidCallback retry) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 38, color: AppColors.muted),
          const SizedBox(height: 8),
          Text(message),
          TextButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    ),
  );
}

class _DestinationCarousel extends StatefulWidget {
  const _DestinationCarousel({
    required this.cities,
    required this.selected,
    required this.onPreview,
    required this.onSelect,
  });

  final List<City> cities;
  final String? selected;
  final ValueChanged<City> onPreview;
  final ValueChanged<String> onSelect;

  @override
  State<_DestinationCarousel> createState() => _DestinationCarouselState();
}

class _DestinationCarouselState extends State<_DestinationCarousel> {
  late final PageController _pageController;
  int _previewIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: .86);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.cities.isNotEmpty) {
        widget.onPreview(widget.cities.first);
      }
    });
  }

  @override
  void didUpdateWidget(covariant _DestinationCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.cities.length != widget.cities.length) {
      _previewIndex = 0;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.cities.isNotEmpty) {
          widget.onPreview(widget.cities.first);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cities.isEmpty) {
      return const Center(child: Text('No destinations available'));
    }

    return PageView.builder(
      controller: _pageController,
      itemCount: widget.cities.length,
      physics: const BouncingScrollPhysics(),
      onPageChanged: (index) {
        setState(() => _previewIndex = index);
        widget.onPreview(widget.cities[index]);
      },
      itemBuilder: (context, index) {
        final city = widget.cities[index];
        final isPreview = index == _previewIndex;
        final isSelected = city.name == widget.selected;

        return AnimatedScale(
          scale: isPreview ? 1.0 : .93,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOutCubic,
            margin: const EdgeInsets.fromLTRB(6, 8, 6, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: isSelected
                    ? AppColors.teal
                    : isPreview
                    ? Colors.white.withValues(alpha: .9)
                    : Colors.transparent,
                width: isSelected ? 3 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? AppColors.teal.withValues(alpha: .28)
                      : Colors.black.withValues(alpha: isPreview ? .20 : .09),
                  blurRadius: isSelected ? 25 : 18,
                  spreadRadius: isSelected ? 1 : 0,
                  offset: const Offset(0, 9),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SvgPicture.network(
                    city.imageUrl,
                    fit: BoxFit.cover,
                    placeholderBuilder: (_) => Container(
                      color: AppColors.navy,
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.navy,
                      child: const Icon(
                        Icons.travel_explore_rounded,
                        color: Colors.white,
                        size: 55,
                      ),
                    ),
                  ),

                  // Cinematic gradient
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [.0, .35, .65, 1],
                        colors: [
                          Color(0x18000000),
                          Colors.transparent,
                          Color(0x80071C2E),
                          Color(0xF2071C2E),
                        ],
                      ),
                    ),
                  ),

                  // Selected indicator - top right only
                  if (isSelected)
                    Positioned(
                      top: 17,
                      right: 17,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) {
                          return ScaleTransition(
                            scale: animation,
                            child: FadeTransition(
                              opacity: animation,
                              child: child,
                            ),
                          );
                        },
                        child: Container(
                          key: const ValueKey('selected'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.teal,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.teal.withValues(alpha: .35),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                color: Colors.white,
                                size: 15,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'SELECTED',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: .8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Destination information
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          city.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            height: 1.15,
                            letterSpacing: -.5,
                            fontWeight: FontWeight.w900,
                            shadows: [
                              Shadow(color: Colors.black45, blurRadius: 12),
                            ],
                          ),
                        ),

                        const SizedBox(height: 7),

                        Text(
                          isSelected
                              ? 'Ready for your journey'
                              : 'Discover your next destination',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .82),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),

                        // Hide button completely after selection
                        if (!isSelected) ...[
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 48,
                            width: double.infinity,
                            child: _AnimatedDestinationButton(
                              key: ValueKey(city.name),
                              isSelected: false,
                              onPressed: () {
                                widget.onSelect(city.name);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Selected card accent
                  if (isSelected)
                    Positioned(
                      left: 0,
                      top: 65,
                      bottom: 65,
                      child: Container(
                        width: 4,
                        decoration: BoxDecoration(
                          color: AppColors.teal,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LegTile extends StatelessWidget {
  const _LegTile({required this.index, required this.leg});
  final int index;
  final FlightConnection leg;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFE5F4F3),
        child: Text(
          '$index',
          style: const TextStyle(
            color: AppColors.navy,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text(
        '${leg.from}  →  ${leg.to}',
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      subtitle: Text('Flight connection $index'),
      trailing: Text(
        '€${leg.price.toStringAsFixed(2)}',
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: AppColors.navy,
        ),
      ),
    ),
  );
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      children: [
        Icon(icon, size: 38, color: AppColors.teal),
        const SizedBox(height: 10),
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        const SizedBox(height: 5),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted),
        ),
      ],
    ),
  );
}

class _RouteMap extends StatelessWidget {
  const _RouteMap({required this.route});

  final RouteResult route;

  @override
  Widget build(BuildContext context) {
    final points = <LatLng>[
      LatLng(
        route.legs.first.fromCoordinates.latitude,
        route.legs.first.fromCoordinates.longitude,
      ),
      ...route.legs.map(
        (leg) =>
            LatLng(leg.toCoordinates.latitude, leg.toCoordinates.longitude),
      ),
    ];

    final markers = <Marker>[
      for (var i = 0; i < points.length; i++)
        Marker(
          point: points[i],
          width: 115,
          height: 65,
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 5),
                  ],
                ),
                child: Text(
                  i == 0 ? route.legs.first.from : route.legs[i - 1].to,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                ),
              ),
              Icon(
                i == 0
                    ? Icons.flight_takeoff
                    : i == points.length - 1
                    ? Icons.location_on
                    : Icons.flight,
                color: AppColors.teal,
                size: 30,
              ),
            ],
          ),
        ),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 320,
        child: FlutterMap(
          options: MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: points,
              padding: const EdgeInsets.all(65),
            ),
            minZoom: 2,
            maxZoom: 18,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'YOUR_ACTUAL_APP_PACKAGE_NAME',
            ),

            PolylineLayer(
              polylines: [
                Polyline(points: points, strokeWidth: 4, color: AppColors.teal),
              ],
            ),

            MarkerLayer(markers: markers),

            Align(
              alignment: Alignment.bottomRight,
              child: Container(
                margin: const EdgeInsets.all(8),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                color: Colors.white.withValues(alpha: 0.9),
                child: const Text(
                  '© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/*class _RouteMap extends StatelessWidget {
  const _RouteMap({required this.route});
  final RouteResult route;
  @override
  Widget build(BuildContext context) {
    final points = <LatLng>[
      LatLng(
        route.legs.first.fromCoordinates.latitude,
        route.legs.first.fromCoordinates.longitude,
      ),
      ...route.legs.map(
        (e) => LatLng(e.toCoordinates.latitude, e.toCoordinates.longitude),
      ),
    ];
    final markers = <Marker>{
      for (var i = 0; i < points.length; i++)
        Marker(
          markerId: MarkerId('city_$i'),
          position: points[i],
          infoWindow: InfoWindow(
            title: i == 0 ? route.legs.first.from : route.legs[i - 1].to,
          ),
        ),
    };
    final lines = <Polyline>{
      for (var i = 0; i < route.legs.length; i++)
        Polyline(
          polylineId: PolylineId('leg_$i'),
          points: [points[i], points[i + 1]],
          color: AppColors.teal,
          width: 5,
        ),
    };
    final first = points.first;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 290,
        child: GoogleMap(
          initialCameraPosition: CameraPosition(target: first, zoom: 3),
          markers: markers,
          polylines: lines,
          mapToolbarEnabled: false,
          zoomControlsEnabled: true,
          onMapCreated: (controller) {
            if (points.length > 1) {
              final latitudes = points.map((p) => p.latitude);
              final longitudes = points.map((p) => p.longitude);
              controller.animateCamera(
                CameraUpdate.newLatLngBounds(
                  LatLngBounds(
                    southwest: LatLng(
                      latitudes.reduce((a, b) => a < b ? a : b),
                      longitudes.reduce((a, b) => a < b ? a : b),
                    ),
                    northeast: LatLng(
                      latitudes.reduce((a, b) => a > b ? a : b),
                      longitudes.reduce((a, b) => a > b ? a : b),
                    ),
                  ),
                  48,
                ),
              );
            }
          },
        ),
      ),
    );
  }
}*/

/// A destination action button whose airplane flies across the label before
/// confirming the selection. The actual selection remains controlled by the
/// parent widget, so previewing/swiping never changes the chosen destination.
class _AnimatedDestinationButton extends StatefulWidget {
  const _AnimatedDestinationButton({
    required this.isSelected,
    required this.onPressed,
    required ValueKey<String> key,
  });

  final bool isSelected;
  final VoidCallback onPressed;

  @override
  State<_AnimatedDestinationButton> createState() =>
      _AnimatedDestinationButtonState();
}

class _AnimatedDestinationButtonState extends State<_AnimatedDestinationButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    )..addStatusListener(_handleAnimationStatus);
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      widget.onPressed();
      setState(() => _isAnimating = false);
      _controller.reset();
    }
  }

  void _startSelectionAnimation() {
    if (widget.isSelected || _isAnimating) return;
    setState(() => _isAnimating = true);
    _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant _AnimatedDestinationButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected && !oldWidget.isSelected) {
      _controller.stop();
      _controller.reset();
      _isAnimating = false;
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.isSelected;

    return SizedBox(
      height: 44,
      width: 190,
      child: ElevatedButton(
        onPressed: selected || _isAnimating ? null : _startSelectionAnimation,
        style: ElevatedButton.styleFrom(
          backgroundColor: selected ? AppColors.teal : Colors.white,
          foregroundColor: selected ? Colors.white : AppColors.navy,
          disabledBackgroundColor: AppColors.teal,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final travelDistance = (constraints.maxWidth - 34)
                .clamp(0.0, double.infinity)
                .toDouble();

            return Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.hardEdge,
              children: [
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 160),
                  opacity: _isAnimating ? 0.22 : 1,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        selected
                            ? Icons.check_circle
                            : Icons.flight_takeoff_rounded,
                        size: 18,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        selected ? 'Selected' : 'Select destination',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                if (_isAnimating)
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Positioned(
                        left:
                            5 +
                            travelDistance *
                                Curves.easeInOutCubic.transform(
                                  _controller.value,
                                ),
                        child: child!,
                      );
                    },
                    child: const Icon(
                      Icons.flight_takeoff_rounded,
                      size: 23,
                      color: AppColors.navy,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
