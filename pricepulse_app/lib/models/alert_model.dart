/// Mô hình dữ liệu đại diện cho một thông báo cảnh báo giảm giá tự động.
///
/// Chịu trách nhiệm ánh xạ phản hồi JSON từ nhóm endpoint `/api/v1/alerts/`
/// sang đối tượng Dart bất biến để hiển thị trong trung tâm thông báo
/// và theo dõi trạng thái đã đọc của người dùng.
class AlertModel {
  final int id;
  final int productId;
  final double oldPrice;
  final double newPrice;
  final double targetPrice;
  final String message;
  final bool isRead;
  final DateTime triggeredAt;

  const AlertModel({
    required this.id,
    required this.productId,
    required this.oldPrice,
    required this.newPrice,
    required this.targetPrice,
    required this.message,
    required this.isRead,
    required this.triggeredAt,
  });

  /// Khởi tạo [AlertModel] từ gói tin JSON endpoint `/alerts/`.
  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      id: json['id'] as int,
      productId: json['product_id'] as int,
      oldPrice: double.parse(json['old_price'].toString()),
      newPrice: double.parse(json['new_price'].toString()),
      targetPrice: double.parse(json['target_price'].toString()),
      message: json['message'] as String,
      isRead: json['is_read'] as bool? ?? false,
      triggeredAt: DateTime.parse(json['triggered_at'] as String),
    );
  }
}