// Tầng Service giao tiếp mạng (HTTP Client) giữa ứng dụng Flutter và máy chủ pricepulse-api.
// Chịu trách nhiệm đóng gói các yêu cầu REST API (GET, POST, PATCH, DELETE),
// áp dụng timeout, giải mã chuẩn UTF-8 và chuyển đổi JSON sang các lớp Model.

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import '../models/alert_model.dart';
import '../models/analytics_model.dart';
import '../models/product_model.dart';

/// Lớp dịch vụ tập trung toàn bộ các lời gọi API tới Backend `PricePulse`.
class PricePulseApi {
  final http.Client _client;

  /// Cho phép truyền [http.Client] tùy chỉnh (hữu ích khi viết Unit Test giả lập mạng).
  PricePulseApi({http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> get _headers => const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  /// Trích xuất thông báo lỗi chi tiết từ trường `detail` của FastAPI.
  String _extractErrorMessage(http.Response response, String fallback) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic> && decoded['detail'] != null) {
        return decoded['detail'].toString();
      }
    } catch (_) {
      // Bỏ qua nếu phản hồi lỗi không phải định dạng JSON
    }
    return '$fallback (${response.statusCode})';
  }

  /// Lấy danh sách tất cả sản phẩm đang theo dõi (`GET /api/v1/products/`).
  Future<List<ProductModel>> getProducts() async {
    try {
      final response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/products/'),
            headers: _headers,
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 200) {
        throw Exception(
          _extractErrorMessage(response, 'Không tải được danh sách sản phẩm'),
        );
      }

      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data
          .map((item) => ProductModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on TimeoutException {
      throw Exception('Quá thời gian chờ phản hồi từ máy chủ.');
    }
  }

  /// Đăng ký theo dõi sản phẩm mới và cào giá lần đầu (`POST /api/v1/products/`).
  Future<ProductModel> createProduct({
    required String name,
    required String url,
    required double targetPrice,
    String currency = 'VND',
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('${ApiConfig.baseUrl}/products/'),
            headers: _headers,
            body: jsonEncode({
              'name': name,
              'url': url,
              'target_price': targetPrice,
              'currency': currency,
            }),
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 201) {
        throw Exception(
          _extractErrorMessage(response, 'Lỗi khi thêm sản phẩm mới'),
        );
      }

      return ProductModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on TimeoutException {
      throw Exception(
        'Quá thời gian chờ cào giá từ trang web nguồn. Vui lòng thử lại.',
      );
    }
  }

  /// Kích hoạt cào giá thủ công ngay lập tức (`POST /api/v1/products/{id}/scrape`).
  Future<ProductModel> triggerManualScrape(int productId) async {
    try {
      final response = await _client
          .post(
            Uri.parse('${ApiConfig.baseUrl}/products/$productId/scrape'),
            headers: _headers,
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 200) {
        throw Exception(
          _extractErrorMessage(response, 'Lỗi khi quét giá sản phẩm'),
        );
      }

      return ProductModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on TimeoutException {
      throw Exception('Quá thời gian chờ quét giá sản phẩm.');
    }
  }

  /// Xóa sản phẩm khỏi danh sách theo dõi (`DELETE /api/v1/products/{id}`).
  Future<void> deleteProduct(int productId) async {
    try {
      final response = await _client
          .delete(
            Uri.parse('${ApiConfig.baseUrl}/products/$productId'),
            headers: _headers,
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 204) {
        throw Exception(
          _extractErrorMessage(response, 'Lỗi khi xóa sản phẩm'),
        );
      }
    } on TimeoutException {
      throw Exception('Quá thời gian chờ xóa sản phẩm.');
    }
  }

  /// Lấy dữ liệu thống kê tổng hợp và lịch sử giá (`GET /api/v1/analytics/{id}`).
  Future<PriceAnalyticsModel> getProductAnalytics(int productId) async {
    try {
      final response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/analytics/$productId'),
            headers: _headers,
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 200) {
        throw Exception(
          _extractErrorMessage(response, 'Không tải được dữ liệu phân tích'),
        );
      }

      return PriceAnalyticsModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on TimeoutException {
      throw Exception('Quá thời gian chờ tải dữ liệu biểu đồ.');
    }
  }

  /// Lấy danh sách thông báo giảm giá (`GET /api/v1/alerts/`).
  Future<List<AlertModel>> getAlerts({bool unreadOnly = false}) async {
    try {
      final response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/alerts/?unread_only=$unreadOnly'),
            headers: _headers,
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 200) {
        throw Exception(
          _extractErrorMessage(response, 'Không tải được danh sách cảnh báo'),
        );
      }

      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data
          .map((item) => AlertModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on TimeoutException {
      throw Exception('Quá thời gian chờ tải thông báo.');
    }
  }

  /// Đánh dấu một cảnh báo là đã đọc (`PATCH /api/v1/alerts/{id}/read`).
  Future<void> markAlertAsRead(int alertId) async {
    try {
      final response = await _client
          .patch(
            Uri.parse('${ApiConfig.baseUrl}/alerts/$alertId/read'),
            headers: _headers,
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 200) {
        throw Exception(
          _extractErrorMessage(response, 'Lỗi cập nhật trạng thái cảnh báo'),
        );
      }
    } on TimeoutException {
      throw Exception('Quá thời gian chờ cập nhật thông báo.');
    }
  }
}