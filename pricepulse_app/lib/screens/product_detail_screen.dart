// Màn hình chi tiết và phân tích biến động giá của một sản phẩm cụ thể.
// Chịu trách nhiệm gọi endpoint `/api/v1/analytics/{product_id}`, hiển thị các chỉ số
// thống kê tổng hợp, vẽ biểu đồ chuỗi thời gian kèm đường ngưỡng giá mục tiêu
// và liệt kê nhật ký các lần ghi nhận giá.

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/analytics_model.dart';
import '../models/product_model.dart';
import '../services/pricepulse_api.dart';

/// Màn hình hiển thị biểu đồ lịch sử giá và số liệu phân tích của [product].
class ProductDetailScreen extends StatefulWidget {
  final ProductModel product;
  final PricePulseApi? api;

  const ProductDetailScreen({
    super.key,
    required this.product,
    this.api,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final PricePulseApi _api;

  PriceAnalyticsModel? _analytics;
  bool _isLoading = true;
  bool _isScraping = false;
  bool _hasUpdated = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? PricePulseApi();
    _loadAnalytics();
  }

  /// Tải dữ liệu thống kê và chuỗi lịch sử giá từ Backend.
  Future<void> _loadAnalytics({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final data = await _api.getProductAnalytics(widget.product.id);
      if (!mounted) return;
      setState(() {
        _analytics = data;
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

  /// Kích hoạt quét giá mới ngay tại màn hình chi tiết và làm mới biểu đồ.
  Future<void> _handleManualScrape() async {
    setState(() => _isScraping = true);
    try {
      await _api.triggerManualScrape(widget.product.id);
      await _loadAnalytics(showLoading: false);
      _hasUpdated = true;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã cập nhật điểm giá mới vào biểu đồ.'),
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
        setState(() => _isScraping = false);
      }
    }
  }

  /// Định dạng tiền tệ chuẩn theo đơn vị của sản phẩm.
  String _formatCurrency(double? amount) {
    if (amount == null) return '--';
    final currency = widget.product.currency.toUpperCase();
    if (currency == 'VND') {
      return '${NumberFormat('#,##0', 'vi_VN').format(amount)} ₫';
    }
    return '${NumberFormat('#,##0.##', 'en_US').format(amount)} $currency';
  }

  /// Định dạng rút gọn số tiền cho trục tung (Y-Axis) của biểu đồ.
  String _formatCompactPrice(double value) {
    final currency = widget.product.currency.toUpperCase();
    if (currency == 'VND') {
      if (value >= 1000000) {
        return '${(value / 1000000).toStringAsFixed(1)}M';
      }
      if (value >= 1000) {
        return '${(value / 1000).toStringAsFixed(0)}K';
      }
    }
    return NumberFormat('#,##0.##', 'en_US').format(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_hasUpdated);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.tonalIcon(
                onPressed: _isScraping ? null : _handleManualScrape,
                icon: _isScraping
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 18),
                label: Text(_isScraping ? 'Đang quét' : 'Quét giá mới'),
              ),
            ),
          ],
        ),
        body: _buildBody(theme, colorScheme),
      ),
    );
  }

  Widget _buildBody(ThemeData theme, ColorScheme colorScheme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null || _analytics == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.analytics_outlined, size: 56, color: colorScheme.error),
              const SizedBox(height: 12),
              Text(
                _errorMessage ?? 'Không tải được dữ liệu phân tích.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _loadAnalytics(),
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    final analytics = _analytics!;
    final history = analytics.history;
    final reversedHistory = history.reversed.toList();
    final changePercent = analytics.priceChangePercent;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1. Thẻ tóm tắt giá hiện tại, mục tiêu và tỷ lệ biến động
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            analytics.productName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (changePercent != null)
                          _PriceChangeBadge(percent: changePercent),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SelectableText(
                      widget.product.url,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                            const SizedBox(height: 4),
                            Text(
                              _formatCurrency(analytics.currentPrice),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Ngưỡng mục tiêu',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatCurrency(analytics.targetPrice),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 2. Hàng 3 chỉ số thống kê: Thấp nhất - Trung bình - Cao nhất
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Thấp nhất',
                    value: _formatCurrency(analytics.lowestPrice),
                    valueColor: Colors.green.shade700,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    label: 'Trung bình',
                    value: _formatCurrency(analytics.averagePrice),
                    valueColor: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    label: 'Cao nhất',
                    value: _formatCurrency(analytics.highestPrice),
                    valueColor: colorScheme.error,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // 3. Biểu đồ biến động giá theo thời gian
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 22, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Biểu đồ lịch sử giá (${history.length} mốc)',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 16,
                              height: 2,
                              color: Colors.green.shade600,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Mục tiêu',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (history.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: Text('Chưa có đủ điểm dữ liệu để vẽ biểu đồ.'),
                        ),
                      )
                    else
                      SizedBox(
                        height: 260,
                        child: _buildPriceChart(
                          history: history,
                          targetPrice: analytics.targetPrice,
                          colorScheme: colorScheme,
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // 4. Bảng nhật ký các lần ghi nhận giá
            Text(
              'Nhật ký quét giá gần đây',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 0,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: reversedHistory.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final point = reversedHistory[index];
                  final isReached = point.price <= analytics.targetPrice;
                  final timeStr = DateFormat('dd/MM/yyyy HH:mm:ss')
                      .format(point.recordedAt.toLocal());

                  return ListTile(
                    dense: true,
                    leading: Icon(
                      isReached ? Icons.check_circle : Icons.circle_outlined,
                      size: 18,
                      color: isReached
                          ? Colors.green.shade700
                          : colorScheme.outline,
                    ),
                    title: Text(
                      _formatCurrency(point.price),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isReached
                            ? Colors.green.shade700
                            : colorScheme.onSurface,
                      ),
                    ),
                    trailing: Text(
                      timeStr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Dựng biểu đồ đường `LineChart` kèm đường tham chiếu giá mục tiêu.
  Widget _buildPriceChart({
    required List<PriceHistoryPoint> history,
    required double targetPrice,
    required ColorScheme colorScheme,
  }) {
    final spots = <FlSpot>[];
    for (var i = 0; i < history.length; i++) {
      spots.add(FlSpot(i.toDouble(), history[i].price));
    }

    // Tính biên trên/dưới bao gồm cả targetPrice để đường mục tiêu luôn nằm gọn trong khung nhìn
    final allValues = [...history.map((e) => e.price), targetPrice];
    final minVal = allValues.reduce(math.min);
    final maxVal = allValues.reduce(math.max);
    final span = (maxVal - minVal).abs();
    final padding = span == 0 ? (maxVal * 0.1).clamp(1.0, double.infinity) : span * 0.15;

    final minY = math.max(0.0, minVal - padding);
    final maxY = maxVal + padding;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: math.max(0, history.length - 1).toDouble(),
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: targetPrice,
              color: Colors.green.shade600,
              strokeWidth: 1.5,
              dashArray: [6, 4],
            ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 54,
              getTitlesWidget: (value, meta) {
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                return Text(
                  _formatCompactPrice(value),
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: math.max(1, (history.length / 4).ceilToDouble()),
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= history.length) {
                  return const SizedBox.shrink();
                }
                final dateStr = DateFormat('dd/MM')
                    .format(history[idx].recordedAt.toLocal());
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    dateStr,
                    style: TextStyle(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => colorScheme.inverseSurface,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final idx = spot.x.toInt();
                final timeLabel = (idx >= 0 && idx < history.length)
                    ? DateFormat('dd/MM HH:mm')
                        .format(history[idx].recordedAt.toLocal())
                    : '';
                return LineTooltipItem(
                  '${_formatCurrency(spot.y)}\n$timeLabel',
                  TextStyle(
                    color: colorScheme.onInverseSurface,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: colorScheme.primary,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: history.length <= 20),
            belowBarData: BarAreaData(
              show: true,
              color: colorScheme.primary.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thẻ con hiển thị một chỉ số thống kê (Thấp nhất / Trung bình / Cao nhất).
class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          children: [
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Huy hiệu hiển thị phần trăm tăng/giảm giá so với điểm ghi nhận đầu tiên.
class _PriceChangeBadge extends StatelessWidget {
  final double percent;

  const _PriceChangeBadge({required this.percent});

  @override
  Widget build(BuildContext context) {
    final isDown = percent < 0;
    final isFlat = percent == 0;
    final color = isFlat
        ? Colors.grey.shade700
        : isDown
            ? Colors.green.shade700
            : Colors.red.shade700;
    final icon = isFlat
        ? Icons.remove
        : isDown
            ? Icons.trending_down
            : Icons.trending_up;
    final prefix = percent > 0 ? '+' : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            '$prefix${percent.toStringAsFixed(1)}%',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}