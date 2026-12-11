class Coordinates {
  const Coordinates(this.latitude, this.longitude);
  final double latitude;
  final double longitude;
}

class FlightConnection {
  const FlightConnection({
    required this.from, required this.to, required this.price,
    required this.fromCoordinates, required this.toCoordinates,
  });
  final String from;
  final String to;
  final double price;
  final Coordinates fromCoordinates;
  final Coordinates toCoordinates;
}

class RouteResult {
  const RouteResult({required this.legs, required this.totalPrice});
  final List<FlightConnection> legs;
  final double totalPrice;
  int get stops => legs.isEmpty ? 0 : legs.length - 1;
}
