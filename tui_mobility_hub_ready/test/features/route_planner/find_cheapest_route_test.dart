import 'package:flutter_test/flutter_test.dart';
import 'package:tui_mobility_hub/features/route_planner/domain/find_cheapest_route.dart';
import 'package:tui_mobility_hub/features/route_planner/domain/flight_connection.dart';

const a = Coordinates(0, 0);
const b = Coordinates(1, 1);
const c = Coordinates(2, 2);
const d = Coordinates(3, 3);

FlightConnection flight(String from, String to, double price, Coordinates x, Coordinates y) =>
    FlightConnection(from: from, to: to, price: price, fromCoordinates: x, toCoordinates: y);

void main() {
  const finder = FindCheapestRoute();

  test('chooses the cheapest indirect route over expensive direct flight', () {
    final result = finder(
      connections: [
        flight('A', 'D', 500, a, d),
        flight('A', 'B', 100, a, b),
        flight('B', 'C', 80, b, c),
        flight('C', 'D', 70, c, d),
      ],
      departure: 'A', destination: 'D',
    );
    expect(result, isNotNull);
    expect(result!.totalPrice, 250);
    expect(result.legs.map((e) => e.from).toList(), ['A', 'B', 'C']);
    expect(result.legs.map((e) => e.to).toList(), ['B', 'C', 'D']);
  });

  test('returns null when no route exists', () {
    expect(finder(connections: [flight('A', 'B', 10, a, b)], departure: 'A', destination: 'Z'), isNull);
  });

  test('ignores negative price edges', () {
    expect(finder(connections: [flight('A', 'B', -10, a, b)], departure: 'A', destination: 'B'), isNull);
  });

  test('returns null for same city', () {
    expect(finder(connections: [], departure: 'A', destination: 'A'), isNull);
  });
}
