// Thành phần giao diện (Widget) hiển thị thẻ thông tin tóm tắt của một sản phẩm.
// Chịu trách nhiệm trình bày giá hiện tại, giá mục tiêu, trạng thái chạm ngưỡng
// và cung cấp các nút thao tác nhanh (Quét giá ngay, Xóa sản phẩm, Xem chi tiết).

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/product_model.dart';

/// Thẻ hiển thị thông tin và trạng thái theo dõi giá của một [ProductModel].
class ProductCard extends StatelessWidget {
  final ProductModel product;
  final bool isScraping;
  final VoidCallback onScrape;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.isScraping,
    required this.onScrape,
    required this.onDelete,
    this.onTap,
  });

  /// Định dạng số tiền theo từng loại đơn vị tiền tệ.
  String _formatCurrency(double amount, String currency) {
    if (currency.toUpperCase() == 'VND') {
      final formatter = NumberFormat('#,##0', 'vi_VN');
      return '${formatter.format(amount)} ₫';
    }
    final formatter = NumberFormat('#,##0.##', 'en_US');
    return '${formatter.format(amount)} ${currency.toUpperCase()}';
  }

  /// Trích xuất tên miền gọn gàng từ đường dẫn gốc để tránh tràn giao diện.
  String _extractDomain(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    if (uri != null && uri.host.isNotEmpty) {
      return uri.host.replaceFirst('www.', '');
    }
    return rawUrl;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isReached = product.isTargetReached;

    // Chuyển mốc thời gian UTC từ PostgreSQL sang múi giờ địa phương (UTC+7)
    final localUpdated = product.updatedAt.toLocal();
    final formattedTime = DateFormat('dd/MM HH:mm').format(localUpdated);

    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isReached
              ? Colors.green.shade400
              : colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: isReached ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 1. Phần đầu: Tên sản phẩm, tên miền & Huy hiệu chạm giá mục tiêu
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isReached)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.green.shade300),
                          ),
                          child: Text(
                            'Chạm mục tiêu',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.green.shade800,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.language,
                        size: 14,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _extractDomain(product.url),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const Divider(height: 24),

              // 2. Phần giữa: Đối chiếu Giá hiện tại và Giá mục tiêu
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Giá hiện tại',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.currentPrice != null
                            ? _formatCurrency(
                                product.currentPrice!,
                                product.currency,
                              )
                            : 'Đang chờ quét...',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isReached
                              ? Colors.green.shade700
                              : colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Mục tiêu',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatCurrency(product.targetPrice, product.currency),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 3. Phần chân thẻ: Thời gian cập nhật & Các nút hành động
              Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    formattedTime,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  FilledButton.tonalIcon(
                    onPressed: isScraping ? null : onScrape,
                    icon: isScraping
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh, size: 16),
                    label: Text(isScraping ? 'Đang quét' : 'Quét giá'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: isScraping ? null : onDelete,
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: colorScheme.error,
                    tooltip: 'Xóa sản phẩm',
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}