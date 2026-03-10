import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../core/constants/api_constants.dart';
import '../core/cart_manager.dart';

class CartCheckoutScreen extends StatefulWidget {
  const CartCheckoutScreen({Key? key}) : super(key: key);

  @override
  _CartCheckoutScreenState createState() => _CartCheckoutScreenState();
}

class _CartCheckoutScreenState extends State<CartCheckoutScreen> {
  String _selectedWallet = 'floosak'; // default wallet
  final _jaibCodeController = TextEditingController();
  bool _isLoading = false;

  void _checkout() async {
    if (CartManager.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('السلة فارغة!')),
      );
      return;
    }

    if (_selectedWallet == 'jaib' && _jaibCodeController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال رمز جيب')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse(ApiConstants.checkoutEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'wallet': _selectedWallet,
          'amount': CartManager.totalAmount,
          'items': CartManager.items,
          if (_selectedWallet == 'jaib') 'code': _jaibCodeController.text,
        }),
      );

      final responseData = jsonDecode(response.body);

      setState(() => _isLoading = false);

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (_selectedWallet == 'floosak') {
          // Require OTP
          String refId = responseData['data']['wallet_reference_id']?.toString() ?? '';
          if (!mounted) return;
          _showOtpDialog(refId);
        } else {
          CartManager.clear();
          if (!mounted) return;
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              title: const Text('عملية ناجحة'),
              content: Text(responseData['message'] ?? 'تم الدفع بنجاح'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Close Dialog
                    Navigator.of(context).pop(); // Go back to products
                  },
                  child: const Text('موافق'),
                )
              ],
            ),
          );
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(responseData['message'] ?? 'فشلت عملية الدفع')),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ في الاتصال بالخادم: $e')),
      );
    }
  }

  void _showOtpDialog(String referenceId) {
    final otpController = TextEditingController();
    bool isConfirming = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('تأكيد الدفع (فلوسك)'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('يرجى إدخال رمز التحقق (OTP) المرسل إلى جوالك'),
                const SizedBox(height: 10),
                TextField(
                  controller: otpController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'رمز التحقق',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('إلغاء'),
              ),
              isConfirming
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: () async {
                        if (otpController.text.isEmpty) return;
                        setDialogState(() => isConfirming = true);

                        try {
                          final response = await http.post(
                            Uri.parse(ApiConstants.confirmOtpEndpoint),
                            headers: {
                              'Content-Type': 'application/json',
                              'Accept': 'application/json',
                            },
                            body: jsonEncode({
                              'wallet_reference_id': referenceId,
                              'otp': otpController.text,
                              'items': CartManager.items,
                            }),
                          );

                          final result = jsonDecode(response.body);
                          setDialogState(() => isConfirming = false);

                          if (response.statusCode == 200 && result['success'] == true) {
                            CartManager.clear();
                            if (!mounted) return;
                            Navigator.of(context).pop(); // Close OTP dialog
                            showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (context) => AlertDialog(
                                title: const Text('عملية ناجحة'),
                                content: Text(result['message'] ?? 'تم الدفع بنجاح'),
                                actions: [
                                  TextButton(
                                    onPressed: () {
                                      Navigator.of(context).pop(); // Close Success
                                      Navigator.of(context).pop(); // Go back to products
                                    },
                                    child: const Text('موافق'),
                                  )
                                ],
                              ),
                            );
                          } else {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(result['message'] ?? 'رمز التحقق غير صحيح')),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isConfirming = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('حدث خطأ في الاتصال: $e')),
                          );
                        }
                      },
                      child: const Text('تأكيد'),
                    ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سلة المشتريات والدفع')),
      body: Column(
        children: [
          Expanded(
            child: CartManager.items.isEmpty
                ? const Center(child: Text('السلة فارغة'))
                : ListView.builder(
                    itemCount: CartManager.items.length,
                    itemBuilder: (context, index) {
                      final item = CartManager.items[index];
                      return ListTile(
                        title: Text(item['name']),
                        subtitle: Text('الكمية: ${item['quantity']} | السعر: ${item['price']} ريال'),
                        trailing: Text('${(item['price'] as num) * (item['quantity'] as num)} ريال', style: const TextStyle(fontWeight: FontWeight.bold)),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Colors.grey.withOpacity(0.5), spreadRadius: 1, blurRadius: 5, offset: const Offset(0, -2))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('الإجمالي:', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    Text('${CartManager.totalAmount} ريال', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal)),
                  ],
                ),
                const Divider(),
                const Text('اختر وسيلة الدفع:', style: TextStyle(fontWeight: FontWeight.bold)),
                DropdownButton<String>(
                  value: _selectedWallet,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'floosak', child: Text('محفظة فلوسك')),
                    DropdownMenuItem(value: 'jaib', child: Text('محفظة جيب')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedWallet = val);
                  },
                ),
                if (_selectedWallet == 'jaib') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _jaibCodeController,
                    decoration: const InputDecoration(
                      labelText: 'رمز التحقق الخاص بمحفظة جيب (مثال: 1112)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ],
                const SizedBox(height: 15),
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton(
                        onPressed: CartManager.items.isEmpty ? null : _checkout,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 50),
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('تأكيد الدفع', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
