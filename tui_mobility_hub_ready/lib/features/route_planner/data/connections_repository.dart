import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tui_mobility_hub/features/destinations/data/cities_repository.dart';

import '../domain/flight_connection.dart';

final connectionsProvider = FutureProvider<List<FlightConnection>>((ref) async {
  final response = await ref.watch(apiClientProvider).dio.get('/connections');
  final payload = response.data;
  final raw = payload is Map ? payload['connections'] : payload;
  if (raw is! List) {
    throw const FormatException('Invalid /connections response');
  }

  double number(Map source, List<String> keys) {
    for (final key in keys) {
      final value = source[key];
      if (value is num) return value.toDouble();
    }
    throw FormatException('Missing numeric field: $keys');
  }

  return raw.map((item) {
    if (item is! Map) throw const FormatException('Invalid connection record');
    final from = item['from'] ?? item['departureCity'];
    final to = item['to'] ?? item['destinationCity'];
    final price = item['price'];
    if (from is! String || to is! String || price is! num) {
      throw const FormatException('Connection requires from, to and price');
    }
    final coords = item['coordinates'];
    late final Map fromCoords;
    late final Map toCoords;
    if (coords is Map && coords['from'] is Map && coords['to'] is Map) {
      fromCoords = coords['from'] as Map;
      toCoords = coords['to'] as Map;
    } else {
      fromCoords = item;
      toCoords = item;
    }
    return FlightConnection(
      from: from,
      to: to,
      price: price.toDouble(),
      fromCoordinates: Coordinates(
        number(
          fromCoords,
          coords is Map
              ? ['lat', 'latitude']
              : ['departureLatitude', 'fromLat'],
        ),
        number(
          fromCoords,
          coords is Map
              ? ['long', 'lng', 'longitude']
              : ['departureLongitude', 'fromLong', 'fromLng'],
        ),
      ),
      toCoordinates: Coordinates(
        number(
          toCoords,
          coords is Map
              ? ['lat', 'latitude']
              : ['destinationLatitude', 'toLat'],
        ),
        number(
          toCoords,
          coords is Map
              ? ['long', 'lng', 'longitude']
              : ['destinationLongitude', 'toLong', 'toLng'],
        ),
      ),
    );
  }).toList();
});
