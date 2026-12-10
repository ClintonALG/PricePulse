// Màn hình chính (Dashboard) điều phối toàn bộ trạng thái của ứng dụng PricePulse.
// Chịu trách nhiệm tải song song danh sách sản phẩm và cảnh báo từ Backend,
// hiển thị thống kê tổng quan, bố cục thẻ sản phẩm đáp ứng đa kích thước màn hình
// và điều phối các thao tác thêm, quét giá, xóa sản phẩm cũng như xem thông báo.

import 'package:flutter/material.dart';

import '../models/alert_model.dart';
import '../models/product_model.dart';
import '../services/pricepulse_api.dart';
import '../widgets/add_product_dialog.dart';
import '../widgets/alerts_bottom_sheet.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';
/// Màn hình bảng điều khiển trung tâm hiển thị danh sách sản phẩm theo dõi giá.
class DashboardScreen extends StatefulWidget {
  final PricePulseApi? api;

  const DashboardScreen({super.key, this.api});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final PricePulseApi _api;

  List<ProductModel> _products = [];
  List<AlertModel> _alerts = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Lưu tập hợp ID các sản phẩm đang chạy quét giá thủ công để khóa nút riêng lẻ
  // trên từng thẻ mà không làm đóng băng toàn bộ màn hình Dashboard.
  final Set<int> _scrapingProductIds = {};

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? PricePulseApi();
    _loadDashboardData();
  }

  /// Tải đồng thời danh sách sản phẩm và thông báo cảnh báo từ Server.
  Future<void> _loadDashboardData({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      // Gọi song song 2 API độc lập giúp giảm một nửa thời gian chờ tải trang
      final results = await Future.wait([
        _api.getProducts(),
        _api.getAlerts(),
      ]);

      if (!mounted) return;
      setState(() {
        _products = results[0] as List<ProductModel>;
        _alerts = results[1] as List<AlertModel>;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  /// Tải lại riêng danh sách thông báo sau khi người dùng đánh dấu đã đọc.
  Future<void> _refreshAlertsOnly() async {
    try {
      final latestAlerts = await _api.getAlerts();
      if (!mounted) return;
      setState(() => _alerts = latestAlerts);
    } catch (_) {
      // Bỏ qua lỗi nền nhẹ khi đồng bộ lại huy hiệu chuông
    }
  }

  /// Mở hộp thoại thêm sản phẩm mới và đồng bộ lại dữ liệu nếu tạo thành công.
  Future<void> _openAddProductDialog() async {
    final createdProduct = await showDialog<ProductModel>(
      context: context,
      builder: (_) => AddProductDialog(api: _api),
    );

    if (createdProduct != null && mounted) {
      await _loadDashboardData(showLoading: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã thêm "${createdProduct.name}" vào danh sách theo dõi.'),
        ),
      );
    }
  }

  /// Kích hoạt quét giá thủ công cho một sản phẩm cụ thể.
  Future<void> _handleScrapeProduct(ProductModel product) async {
    setState(() => _scrapingProductIds.add(product.id));

    try {
      await _api.triggerManualScrape(product.id);
      await _loadDashboardData(showLoading: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã cập nhật giá mới nhất cho "${product.name}".'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _scrapingProductIds.remove(product.id));
      }
    }
  }

  /// Hiển thị hộp thoại xác nhận trước khi xóa sản phẩm khỏi hệ thống.
  Future<void> _handleDeleteProduct(ProductModel product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text(
          'Bạn có chắc muốn ngừng theo dõi và xóa toàn bộ lịch sử giá của "${product.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _api.deleteProduct(product.id);
      await _loadDashboardData(showLoading: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã xóa "${product.name}".')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  /// Mở ngăn kéo trung tâm thông báo giảm giá.
  void _openAlertsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AlertsBottomSheet(
        alerts: _alerts,
        onMarkAsRead: (alertId) async {
          await _api.markAlertAsRead(alertId);
          await _refreshAlertsOnly();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final unreadAlertsCount = _alerts.where((a) => !a.isRead).length;
    final targetReachedCount =
        _products.where((p) => p.isTargetReached).length;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.insights, color: colorScheme.primary),
            const SizedBox(width: 10),
            const Text(
              'PricePulse',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : () => _loadDashboardData(),
            icon: const Icon(Icons.refresh),
            tooltip: 'Làm mới dữ liệu',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              onPressed: _openAlertsSheet,
              tooltip: 'Cảnh báo giảm giá',
              icon: Badge(
                isLabelVisible: unreadAlertsCount > 0,
                label: Text('$unreadAlertsCount'),
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddProductDialog,
        icon: const Icon(Icons.add),
        label: const Text('Theo dõi sản phẩm'),
      ),
      body: _buildBody(
        theme: theme,
        colorScheme: colorScheme,
        targetReachedCount: targetReachedCount,
        unreadAlertsCount: unreadAlertsCount,
      ),
    );
  }

  Widget _buildBody({
    required ThemeData theme,
    required ColorScheme colorScheme,
    required int targetReachedCount,
    required int unreadAlertsCount,
  }) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 56, color: colorScheme.error),
              const SizedBox(height: 16),
              Text(
                'Không thể kết nối tới máy chủ',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => _loadDashboardData(),
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    if (_products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.price_check_outlined,
                size: 64,
                color: colorScheme.primary.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 16),
              Text(
                'Chưa có sản phẩm nào được theo dõi',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Thêm đường dẫn sản phẩm để hệ thống tự động theo dõi biến động giá.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _openAddProductDialog,
                icon: const Icon(Icons.add),
                label: const Text('Thêm sản phẩm đầu tiên'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadDashboardData(showLoading: false),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final crossAxisCount = width >= 1100
                  ? 3
                  : width >= 700
                      ? 2
                      : 1;

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Thanh 3 thẻ thống kê nhanh ở đầu trang
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              label: 'Đang theo dõi',
                              value: '${_products.length}',
                              icon: Icons.inventory_2_outlined,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              label: 'Chạm mục tiêu',
                              value: '$targetReachedCount',
                              icon: Icons.check_circle_outline,
                              color: Colors.green.shade700,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              label: 'Cảnh báo mới',
                              value: '$unreadAlertsCount',
                              icon: Icons.notifications_active_outlined,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Lưới thẻ sản phẩm tự động co giãn số cột theo độ rộng màn hình
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    sliver: crossAxisCount == 1
                        ? SliverList.separated(
                            itemCount: _products.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) =>
                                _buildProductItem(_products[index]),
                          )
                        : SliverGrid.builder(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              mainAxisExtent: 230,
                            ),
                            itemCount: _products.length,
                            itemBuilder: (context, index) =>
                                _buildProductItem(_products[index]),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildProductItem(ProductModel product) {
    return ProductCard(
      product: product,
      isScraping: _scrapingProductIds.contains(product.id),
      onScrape: () => _handleScrapeProduct(product),
      onDelete: () => _handleDeleteProduct(product),
      onTap: () async {
        final hasUpdated = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(
              product: product,
              api: _api,
            ),
          ),
        );

        if (hasUpdated == true && mounted) {
          await _loadDashboardData(showLoading: false);
        }
      },
    );
  }
}

/// Thẻ nhỏ hiển thị một chỉ số thống kê tổng quan ở đầu Dashboard.
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: color.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}