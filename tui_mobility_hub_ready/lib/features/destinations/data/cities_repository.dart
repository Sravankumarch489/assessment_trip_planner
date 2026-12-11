import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../domain/city.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final citiesProvider = FutureProvider<List<City>>((ref) async {
  final client = ref.watch(apiClientProvider);
  final response = await client.dio.get('/cities');
  final payload = response.data;
  final raw = payload is Map ? payload['cities'] : payload;
  if (raw is! List) throw const FormatException('Invalid /cities response');
  return raw.map((item) {
    if (item is! Map) throw const FormatException('Invalid city record');
    final name = item['name'];
    final image = item['imageUrl'] ?? item['image_url'];
    if (name is! String || image is! String) {
      throw const FormatException('City must contain name and imageUrl');
    }
    return City(name: name, imageUrl: client.resolveImageUrl(image));
  }).toList()..sort((a, b) => a.name.compareTo(b.name));
});
