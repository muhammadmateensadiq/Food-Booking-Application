import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../storage/token_storage.dart';
import 'my_restaurant_screen.dart';

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  List<dynamic> orders = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  Future<void> loadOrders() async {
    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      final data = await ApiService.getRestaurantOrders(token);

      if (!mounted) return;

      setState(() {
        orders = data;
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> changeStatus(int orderId, String status) async {
    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      await ApiService.updateOrderStatus(
        token: token,
        orderId: orderId,
        status: status,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Order $status successfully')));

      await loadOrders();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not update order: $e')));
    }
  }

  Widget buildOrderCard(dynamic order) {
    final id = int.tryParse(order['id'].toString());
    final status = order['status']?.toString() ?? 'pending';
    final total = order['total_amount'] ?? 0;
    final address = order['delivery_address'] ?? 'Not available';

    final restaurant = order['restaurant'] is Map
        ? order['restaurant']['name']?.toString() ?? 'Restaurant'
        : 'Restaurant';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order #${order['id']}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Restaurant: $restaurant'),
            Text('Delivery address: $address'),
            Text('Total: Rs. $total'),
            const SizedBox(height: 8),
            Text(
              'Status: ${status.toUpperCase()}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            if (id != null && status.toLowerCase() == 'pending')
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => changeStatus(id, 'accepted'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('ACCEPT'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => changeStatus(id, 'rejected'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('REJECT'),
                    ),
                  ),
                ],
              ),

            if (id != null && status.toLowerCase() == 'accepted')
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => changeStatus(id, 'completed'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepOrange,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('MARK COMPLETED'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = orders
        .where(
          (order) => order['status']?.toString().toLowerCase() == 'pending',
        )
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Owner Dashboard'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: loadOrders, icon: const Icon(Icons.refresh)),
          IconButton(
            icon: const Icon(Icons.store),
            tooltip: 'My Restaurant',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const MyRestaurantScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load orders'),
                  ElevatedButton(
                    onPressed: loadOrders,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: loadOrders,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Text(
                            'Total Orders',
                            style: TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${orders.length}',
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepOrange,
                            ),
                          ),
                          Text('Pending orders: $pendingCount'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Customer Orders',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  if (orders.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: Text('No customer orders yet')),
                    ),
                  ...orders.map(buildOrderCard),
                ],
              ),
            ),
    );
  }
}
