import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:goldie_alert/features/history/data/historical_gold_price_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'Geçmiş spot ve aynı günün USD/TRY kuru gram TRY fiyatına çevrilir',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.host == 'api.goldprice.dev') {
          return http.Response(
            jsonEncode({
              'bars': [
                {
                  'bar_start': '2026-11-27T00:00:00Z',
                  'close': '31.1034768',
                  'is_closed': false,
                },
                {
                  'bar_start': '2026-11-26T00:00:00Z',
                  'close': '31.1034768',
                  'is_closed': true,
                },
                {
                  'bar_start': '2026-11-25T00:00:00Z',
                  'close': null,
                  'is_closed': true,
                },
                {
                  'bar_start': '2026-11-23T00:00:00Z',
                  'close': '31.1034768',
                  'is_closed': true,
                },
              ],
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode([
            {'date': '2026-11-23', 'rate': 50.59},
            {'date': '2026-11-27', 'rate': 50.71},
          ]),
          200,
        );
      });

      final provider = GoldPriceDevHistoricalProvider(client: client);
      final points = await provider.fetch(now: DateTime(2026, 11, 29, 12));

      expect(points, hasLength(2));
      expect(points.first.time, DateTime.utc(2026, 11, 23));
      expect(points.first.tryPerGram, closeTo(50.59, 0.0001));
      expect(points.last.time, DateTime.utc(2026, 11, 27));
      expect(points.last.tryPerGram, closeTo(50.71, 0.0001));
      expect(requests.map((request) => request.url.host).toSet(), {
        'api.goldprice.dev',
        'api.frankfurter.dev',
      });
      expect(
        requests.every(
          (request) => !request.headers.containsKey('authorization'),
        ),
        isTrue,
      );
    },
  );
}
