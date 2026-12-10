// Hộp thoại (Dialog) nhập liệu để đăng ký theo dõi sản phẩm mới.
// Chịu trách nhiệm kiểm tra tính hợp lệ của dữ liệu đầu vào (Form Validation),
// gửi yêu cầu tạo sản phẩm kèm cào giá lần đầu tới Backend và phản hồi trạng thái.

import 'package:flutter/material.dart';

import '../models/product_model.dart';
import '../services/pricepulse_api.dart';

/// Hộp thoại cho phép người dùng thêm đường dẫn sản phẩm và mức giá mục tiêu.
///
/// Trả về đối tượng [ProductModel] vừa được tạo thông qua `Navigator.pop`
/// nếu đăng ký thành công, hoặc `null` nếu người dùng bấm hủy.
class AddProductDialog extends StatefulWidget {
  final PricePulseApi? api;

  const AddProductDialog({super.key, this.api});

  @override
  State<AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<AddProductDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _urlController = TextEditingController();
  final _targetPriceController = TextEditingController();

  late final PricePulseApi _api;
  String _selectedCurrency = 'VND';
  bool _isSubmitting = false;
  String? _errorMessage;

  static const List<String> _currencies = ['VND', 'USD', 'GBP'];

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? PricePulseApi();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    _targetPriceController.dispose();
    super.dispose();
  }

  /// Kiểm tra hợp lệ toàn bộ biểu mẫu và gửi yêu cầu tạo sản phẩm lên Server.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final createdProduct = await _api.createProduct(
        name: _nameController.text.trim(),
        url: _urlController.text.trim(),
        targetPrice: double.parse(_targetPriceController.text.trim()),
        currency: _selectedCurrency,
      );

      if (!mounted) return;
      Navigator.of(context).pop(createdProduct);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.add_shopping_cart),
            SizedBox(width: 10),
            Text('Theo dõi sản phẩm mới'),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Hiển thị khung báo lỗi từ Backend (ví dụ: trùng URL hoặc lỗi cào giá)
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 18,
                            color: colorScheme.onErrorContainer,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 1. Trường nhập Tên sản phẩm
                  TextFormField(
                    controller: _nameController,
                    enabled: !_isSubmitting,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Tên sản phẩm',
                      hintText: 'Ví dụ: Sách A Light in the Attic',
                      prefixIcon: Icon(Icons.label_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().length < 2) {
                        return 'Vui lòng nhập tên sản phẩm (tối thiểu 2 ký tự).';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // 2. Trường nhập Đường dẫn URL
                  TextFormField(
                    controller: _urlController,
                    enabled: !_isSubmitting,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Đường dẫn (URL)',
                      hintText: 'https://...',
                      prefixIcon: Icon(Icons.link),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Vui lòng dán đường dẫn sản phẩm.';
                      }
                      final uri = Uri.tryParse(value.trim());
                      final isValidScheme =
                          uri?.scheme == 'http' || uri?.scheme == 'https';
                      if (uri == null || !isValidScheme || uri.host.isEmpty) {
                        return 'URL phải bắt đầu bằng http:// hoặc https:// hợp lệ.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // 3. Hàng ngang gồm Giá mục tiêu & Đơn vị tiền tệ
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _targetPriceController,
                          enabled: !_isSubmitting,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: const InputDecoration(
                            labelText: 'Giá mục tiêu',
                            hintText: '50.00',
                            prefixIcon: Icon(Icons.savings_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nhập giá mục tiêu.';
                            }
                            final parsed = double.tryParse(value.trim());
                            if (parsed == null || parsed <= 0) {
                              return 'Giá phải là số > 0.';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          value: _selectedCurrency,
                          decoration: const InputDecoration(
                            labelText: 'Tiền tệ',
                            border: OutlineInputBorder(),
                          ),
                          items: _currencies
                              .map(
                                (currency) => DropdownMenuItem(
                                  value: currency,
                                  child: Text(currency),
                                ),
                              )
                              .toList(),
                          onChanged: _isSubmitting
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _selectedCurrency = value);
                                  }
                                },
                        ),
                      ),
                    ],
                  ),

                  if (_isSubmitting) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Đang kết nối trang nguồn để lấy giá lần đầu...',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          FilledButton.icon(
            onPressed: _isSubmitting ? null : _submit,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check),
            label: Text(_isSubmitting ? 'Đang xử lý...' : 'Theo dõi'),
          ),
        ],
      ),
    );
  }
}