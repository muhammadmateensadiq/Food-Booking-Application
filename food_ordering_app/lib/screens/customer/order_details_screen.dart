import 'package:flutter/material.dart';

import '../../services/api_service.dart';

import 'dart:async';

class OrderDetailsScreen extends StatefulWidget {
  final int orderId;
  final String token;

  const OrderDetailsScreen({
    super.key,
    required this.orderId,
    required this.token,
  });

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  Map<String, dynamic> order = {};
  bool isLoading = true;
  String? errorMessage;
  Timer? refreshTimer;

  @override
  void initState() {
    super.initState();

    loadDetails();

    refreshTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted) {
        loadDetails();
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> loadDetails() async {
    try {
      final data = await ApiService.getOrderDetails(
        token: widget.token,
        orderId: widget.orderId,
      );

      if (!mounted) return;

      setState(() {
        order = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Widget buildStatusTracker(String status) {
    final normalizedStatus = status.toLowerCase();

    if (normalizedStatus == 'rejected') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel, color: Colors.red, size: 30),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Your order has been rejected.',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final steps = ['Pending', 'Accepted', 'Completed'];

    int currentStep = steps.indexWhere(
      (step) => step.toLowerCase() == normalizedStatus,
    );

    if (currentStep < 0) currentStep = 0;

    return Column(
      children: [
        Row(
          children: List.generate(steps.length, (index) {
            final isCompleted = index <= currentStep;

            return Expanded(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: isCompleted
                        ? Colors.green
                        : Colors.grey.shade300,
                    child: Icon(
                      index < currentStep
                          ? Icons.check
                          : index == 0
                          ? Icons.receipt_long
                          : index == 1
                          ? Icons.restaurant
                          : Icons.check_circle,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  if (index != steps.length - 1)
                    Expanded(
                      child: Container(
                        height: 3,
                        color: index < currentStep
                            ? Colors.green
                            : Colors.grey.shade300,
                      ),
                    ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: steps.map((step) {
            return Text(
              step,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            );
          }).toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = order['restaurant'] is Map
        ? order['restaurant']['name']?.toString() ?? 'Restaurant'
        : 'Restaurant';

    final status = order['status']?.toString() ?? 'Pending';

    final items = order['items'] is List
        ? order['items'] as List
        : order['order_items'] is List
        ? order['order_items'] as List
        : [];

    return Scaffold(
      appBar: AppBar(
        title: Text('Order #${widget.orderId}'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? Center(child: Text('Unable to load order: $errorMessage'))
          : RefreshIndicator(
              onRefresh: loadDetails,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #${widget.orderId}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),

                    Text('Restaurant: $restaurant'),
                    const SizedBox(height: 15),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: getStatusColor(status).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Order Status: $status',
                            style: TextStyle(
                              color: getStatusColor(status),
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 25),
                          buildStatusTracker(status),
                          if (status.toLowerCase() == 'pending') ...[
                            const SizedBox(height: 15),
                            const Text(
                              'Waiting for the restaurant to accept your order.',
                            ),
                          ],
                        ],
                      ),
                    ),

                    const Divider(height: 35),

                    const Text(
                      'Delivery Address',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      order['delivery_address']?.toString() ?? 'Not available',
                    ),

                    const Divider(height: 30),

                    const Text(
                      'Ordered Items',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (items.isEmpty) const Text('No item details available'),

                    ...items.map((item) {
                      final name =
                          item['food_name'] ??
                          item['name'] ??
                          (item['food'] is Map
                              ? item['food']['name']
                              : 'Food Item');

                      final quantity = item['quantity'] ?? 1;
                      final price = item['price'] ?? item['food_price'] ?? 0;

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(name.toString()),
                        subtitle: Text('Quantity: $quantity'),
                        trailing: Text('Rs. $price'),
                      );
                    }),

                    const Divider(height: 30),

                    Text('Payment Method: ${order['payment_method'] ?? 'COD'}'),
                    const SizedBox(height: 8),
                    Text(
                      'Payment Status: ${order['payment_status'] ?? 'Unpaid'}',
                    ),
                    const SizedBox(height: 15),

                    Text(
                      'Total Amount: Rs. ${order['total_amount'] ?? 0}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepOrange,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
