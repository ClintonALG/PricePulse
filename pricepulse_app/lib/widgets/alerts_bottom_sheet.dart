// Ngăn kéo giao diện (Modal Bottom Sheet) hiển thị danh sách cảnh báo giảm giá.
// Chịu trách nhiệm phân biệt trực quan thông báo chưa đọc và đã đọc,
// đồng thời gọi callback cập nhật trạng thái lên Backend qua endpoint PATCH.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/alert_model.dart';

/// Ngăn kéo hiển thị danh sách thông báo chạm ngưỡng giá mục tiêu.
class AlertsBottomSheet extends StatefulWidget {
  final List<AlertModel> alerts;
  final Future<void> Function(int alertId) onMarkAsRead;

  const AlertsBottomSheet({
    super.key,
    required this.alerts,
    required this.onMarkAsRead,
  });

  @override
  State<AlertsBottomSheet> createState() => _AlertsBottomSheetState();
}

class _AlertsBottomSheetState extends State<AlertsBottomSheet> {
  // Lưu cục bộ các ID vừa đánh dấu đã đọc để cập nhật giao diện ngay lập tức
  // bên trong BottomSheet mà không cần đóng và mở lại ngăn kéo.
  final Set<int> _locallyReadIds = {};
  final Set<int> _submittingIds = {};

  /// Gửi yêu cầu đánh dấu đã đọc cho một thông báo cụ thể.
  Future<void> _handleMarkAsRead(int alertId) async {
    setState(() => _submittingIds.add(alertId));
    try {
      await widget.onMarkAsRead(alertId);
      if (!mounted) return;
      setState(() {
        _locallyReadIds.add(alertId);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _submittingIds.remove(alertId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final unreadCount = widget.alerts
        .where((a) => !a.isRead && !_locallyReadIds.contains(a.id))
        .length;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
        maxWidth: 640,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Thanh nắm kéo (Drag Handle) chuẩn Material 3
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Tiêu đề ngăn kéo & Bộ đếm chưa đọc
            Row(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Text(
                  'Cảnh báo giảm giá',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                if (unreadCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$unreadCount mới',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  tooltip: 'Đóng',
                ),
              ],
            ),
            const Divider(height: 20),

            // Nội dung danh sách thông báo
            if (widget.alerts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      size: 48,
                      color: colorScheme.outline,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Chưa có cảnh báo giảm giá nào.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.alerts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final alert = widget.alerts[index];
                    final isRead =
                        alert.isRead || _locallyReadIds.contains(alert.id);
                    final isSubmitting = _submittingIds.contains(alert.id);
                    final formattedTime = DateFormat('dd/MM/yyyy HH:mm')
                        .format(alert.triggeredAt.toLocal());

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isRead
                            ? colorScheme.surfaceContainerLowest
                            : colorScheme.primaryContainer.withValues(
                                alpha: 0.25,
                              ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isRead
                              ? colorScheme.outlineVariant.withValues(
                                  alpha: 0.5,
                                )
                              : colorScheme.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: isRead
                                ? colorScheme.surfaceContainerHighest
                                : Colors.green.shade100,
                            child: Icon(
                              Icons.trending_down,
                              size: 20,
                              color: isRead
                                  ? colorScheme.onSurfaceVariant
                                  : Colors.green.shade800,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  alert.message,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: isRead
                                        ? FontWeight.normal
                                        : FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.schedule,
                                      size: 13,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      formattedTime,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const Spacer(),
                                    if (!isRead)
                                      TextButton.icon(
                                        onPressed: isSubmitting
                                            ? null
                                            : () => _handleMarkAsRead(alert.id),
                                        icon: isSubmitting
                                            ? const SizedBox(
                                                width: 12,
                                                height: 12,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.done_all,
                                                size: 16,
                                              ),
                                        label: const Text('Đã đọc'),
                                        style: TextButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                        ),
                                      )
                                    else
                                      Text(
                                        'Đã xem',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: colorScheme.outline,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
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
}