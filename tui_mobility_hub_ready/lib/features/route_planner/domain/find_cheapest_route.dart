import 'package:collection/collection.dart';
import 'flight_connection.dart';

/// Dijkstra shortest path for non-negative flight prices.
/// Time: O((V + E) log V); space: O(V + E).
class FindCheapestRoute {
  const FindCheapestRoute();

  RouteResult? call({
    required List<FlightConnection> connections,
    required String departure,
    required String destination,
  }) {
    if (departure.trim().isEmpty || destination.trim().isEmpty ||
        departure == destination) return null;

    final graph = <String, List<FlightConnection>>{};
    for (final edge in connections) {
      if (edge.price >= 0 && edge.price.isFinite) {
        graph.putIfAbsent(edge.from, () => []).add(edge);
      }
    }

    final costs = <String, double>{departure: 0};
    final previous = <String, FlightConnection>{};
    final visited = <String>{};
    final queue = PriorityQueue<_Node>((a, b) => a.cost.compareTo(b.cost))
      ..add(_Node(departure, 0));

    while (queue.isNotEmpty) {
      final node = queue.removeFirst();
      if (!visited.add(node.city)) continue;
      if (node.city == destination) break;

      for (final edge in graph[node.city] ?? const <FlightConnection>[]) {
        if (visited.contains(edge.to)) continue;
        final candidate = node.cost + edge.price;
        if (candidate < (costs[edge.to] ?? double.infinity)) {
          costs[edge.to] = candidate;
          previous[edge.to] = edge;
          queue.add(_Node(edge.to, candidate));
        }
      }
    }

    if (!costs.containsKey(destination)) return null;
    final legs = <FlightConnection>[];
    var city = destination;
    while (city != departure) {
      final leg = previous[city];
      if (leg == null) return null;
      legs.add(leg);
      city = leg.from;
    }
    final ordered = legs.reversed.toList(growable: false);
    return RouteResult(legs: ordered, totalPrice: costs[destination]!);
  }
}

class _Node {
  const _Node(this.city, this.cost);
  final String city;
  final double cost;
}
