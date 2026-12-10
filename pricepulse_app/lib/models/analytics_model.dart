/// Bộ mô hình dữ liệu phục vụ thống kê và trực quan hóa lịch sử biến động giá.
///
/// Chịu trách nhiệm ánh xạ phản hồi JSON từ endpoint `/api/v1/analytics/{product_id}`
/// bao gồm các chỉ số tổng hợp (thấp nhất, cao nhất, trung bình, phần trăm biến động)
/// và danh sách các điểm giá theo chuỗi thời gian để vẽ biểu đồ.

/// Một điểm dữ liệu giá tại thời điểm cụ thể dùng để dựng trục tọa độ biểu đồ.
class PriceHistoryPoint {
  final int id;
  final int productId;
  final double price;
  final DateTime recordedAt;

  const PriceHistoryPoint({
    required this.id,
    required this.productId,
    required this.price,
    required this.recordedAt,
  });

  /// Khởi tạo [PriceHistoryPoint] từ JSON.
  factory PriceHistoryPoint.fromJson(Map<String, dynamic> json) {
    return PriceHistoryPoint(
      id: json['id'] as int,
      productId: json['product_id'] as int,
      price: double.parse(json['price'].toString()),
      recordedAt: DateTime.parse(json['recorded_at'] as String),
    );
  }
}

/// Dữ liệu thống kê tổng hợp và chuỗi lịch sử giá của một sản phẩm.
class PriceAnalyticsModel {
  final int productId;
  final String productName;
  final double? currentPrice;
  final double targetPrice;
  final double? lowestPrice;
  final double? highestPrice;
  final double? averagePrice;
  final double? priceChangePercent;
  final List<PriceHistoryPoint> history;

  const PriceAnalyticsModel({
    required this.productId,
    required this.productName,
    this.currentPrice,
    required this.targetPrice,
    this.lowestPrice,
    this.highestPrice,
    this.averagePrice,
    this.priceChangePercent,
    required this.history,
  });

  /// Khởi tạo [PriceAnalyticsModel] từ JSON endpoint `/analytics/{product_id}`.
  factory PriceAnalyticsModel.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['history'] as List<dynamic>? ?? [];
    return PriceAnalyticsModel(
      productId: json['product_id'] as int,
      productName: json['product_name'] as String,
      currentPrice: json['current_price'] != null
          ? double.tryParse(json['current_price'].toString())
          : null,
      targetPrice: double.parse(json['target_price'].toString()),
      lowestPrice: json['lowest_price'] != null
          ? double.tryParse(json['lowest_price'].toString())
          : null,
      highestPrice: json['highest_price'] != null
          ? double.tryParse(json['highest_price'].toString())
          : null,
      averagePrice: json['average_price'] != null
          ? double.tryParse(json['average_price'].toString())
          : null,
      priceChangePercent: json['price_change_percent'] != null
          ? (json['price_change_percent'] as num).toDouble()
          : null,
      history: rawHistory
          .map(
            (item) => PriceHistoryPoint.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}