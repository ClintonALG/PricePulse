/// Cấu hình kết nối mạng tới máy chủ `pricepulse-api`.
///
/// Tập trung các hằng số về địa chỉ gốc (Base URL) và thời gian chờ (Timeout)
/// để tầng service tái sử dụng, tránh viết cứng (hard-code) trong từng request.
class ApiConfig {
  /// Địa chỉ gốc của API v1.
  ///
  /// - Dùng `127.0.0.1` khi chạy trên Flutter Web (Chrome/Edge) cùng máy với Backend.
  /// - Đổi sang `http://10.0.2.2:8000/api/v1` nếu chạy trên máy ảo Android Emulator.
  static const String baseUrl = 'http://127.0.0.1:8000/api/v1';

  /// Thời gian chờ phản hồi tối đa cho mỗi yêu cầu HTTP.
  ///
  /// Đặt 20 giây để đủ thời gian cho backend thực hiện cào giá trực tiếp lần đầu.
  static const Duration requestTimeout = Duration(seconds: 20);
}