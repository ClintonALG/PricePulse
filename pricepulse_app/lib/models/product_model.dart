/// Mô hình dữ liệu đại diện cho một sản phẩm đang được theo dõi trên `PricePulse`.
///
/// Chịu trách nhiệm ánh xạ (deserialize) dữ liệu JSON từ nhóm endpoint
/// `/api/v1/products/` sang đối tượng Dart bất biến, đồng thời cung cấp
/// thuộc tính tính toán trạng thái chạm ngưỡng giá mục tiêu.
class ProductModel {
  final int id;
  final String name;
  final String url;
  final double targetPrice;
  final double? currentPrice;
  final String currency;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProductModel({
    required this.id,
    required this.name,
    required this.url,
    required this.targetPrice,
    this.currentPrice,
    required this.currency,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Khởi tạo [ProductModel] từ gói tin JSON trả về bởi Backend.
  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as int,
      name: json['name'] as String,
      url: json['url'] as String,
      // Dùng `.toString()` trước khi parse để đọc an toàn cả kiểu String lẫn num từ Pydantic
      targetPrice: double.parse(json['target_price'].toString()),
      currentPrice: json['current_price'] != null
          ? double.tryParse(json['current_price'].toString())
          : null,
      currency: json['currency'] as String? ?? 'VND',
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /// Kiểm tra giá hiện tại đã giảm chạm hoặc thấp hơn mức giá mục tiêu chưa.
  bool get isTargetReached =>
      currentPrice != null && currentPrice! <= targetPrice;
}