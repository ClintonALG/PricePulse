// Bộ kiểm thử tự động (Unit Test & Widget Test) cho ứng dụng PricePulse.
// Sử dụng MockClient để giả lập phản hồi từ FastAPI, kiểm tra khả năng giải mã
// chuỗi UTF-8 tiếng Việt, ép kiểu số thập phân từ Pydantic và xử lý lỗi HTTP.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:pricepulse_app/main.dart';
import 'package:pricepulse_app/services/pricepulse_api.dart';

void main() {
  group('PricePulseApi Unit Tests', () {
    test('getProducts giải mã chuẩn UTF-8 tiếng Việt và ép kiểu giá thập phân', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, endsWith('/products/'));
        final payload = [
          {
            'id': 1,
            'name': 'Sách lập trình Python nâng cao',
            'url': 'https://books.toscrape.com/catalogue/test_1/index.html',
            'target_price': '60.00',
            'current_price': '51.77',
            'currency': 'GBP',
            'is_active': true,
            'created_at': '2026-12-09T04:00:00Z',
            'updated_at': '2026-12-09T04:41:00Z',
          }
        ];
        return http.Response.bytes(utf8.encode(jsonEncode(payload)), 200);
      });

      final api = PricePulseApi(client: mockClient);
      final products = await api.getProducts();

      expect(products.length, 1);
      expect(products.first.name, 'Sách lập trình Python nâng cao');
      expect(products.first.currentPrice, 51.77);
      expect(products.first.targetPrice, 60.0);
      expect(products.first.isTargetReached, isTrue);
    });

    test('createProduct ném Exception kèm thông báo detail khi server trả lỗi 400', () async {
      final mockClient = MockClient((request) async {
        final errorBody = {
          'detail': 'Đường dẫn sản phẩm này đã tồn tại trong danh sách theo dõi.'
        };
        return http.Response.bytes(utf8.encode(jsonEncode(errorBody)), 400);
      });

      final api = PricePulseApi(client: mockClient);

      expect(
        () => api.createProduct(
          name: 'Test Product',
          url: 'https://books.toscrape.com/test',
          targetPrice: 50.0,
          currency: 'GBP',
        ),
        throwsA(
          predicate(
            (e) =>
                e is Exception &&
                e.toString().contains('Đường dẫn sản phẩm này đã tồn tại'),
          ),
        ),
      );
    });
  });

  group('PricePulseApp Widget Tests', () {
    testWidgets('Khởi chạy ứng dụng và hiển thị tiêu đề PricePulse', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const PricePulseApp());
      expect(find.text('PricePulse'), findsOneWidget);
    });
  });
}