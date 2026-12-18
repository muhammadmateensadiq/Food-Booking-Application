import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../storage/token_storage.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  Map<String, dynamic> cart = {};
  List<dynamic> items = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadCart();
  }

  Future<String?> getToken() async {
    return await TokenStorage.getAccessToken();
  }

  Future<void> loadCart() async {
    try {
      final token = await getToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      final data = await ApiService.getCart(token);

      if (!mounted) return;

      setState(() {
        cart = data;
        items = data['items'] ?? [];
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

  Future<void> changeQuantity(int itemId, int quantity) async {
    if (quantity < 1) return;

    try {
      final token = await getToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      await ApiService.updateCartItem(
        token: token,
        itemId: itemId,
        quantity: quantity,
      );

      await loadCart();
    } catch (e) {
      showMessage('Could not update quantity');
    }
  }

  Future<void> removeItem(int itemId) async {
    try {
      final token = await getToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      await ApiService.removeCartItem(token: token, itemId: itemId);

      await loadCart();
      showMessage('Item removed');
    } catch (e) {
      showMessage('Could not remove item');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  double get totalAmount {
    return items.fold<double>(0, (sum, item) {
      final price =
          double.tryParse(
            item['food_price']?.toString() ?? item['price']?.toString() ?? '0',
          ) ??
          0;

      final quantity = int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;

      return sum + (price * quantity);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],

      appBar: AppBar(
        title: const Text('My Cart'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load cart'),
                  ElevatedButton(
                    onPressed: loadCart,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            )
          : items.isEmpty
          ? const Center(
              child: Text('Your cart is empty', style: TextStyle(fontSize: 18)),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];

                      final food = item['food'] is Map ? item['food'] : {};

                      final name = food['name'] ?? 'Food Item';

                      final price =
                          double.tryParse(
                            item['food_price']?.toString() ??
                                item['price']?.toString() ??
                                food['price']?.toString() ??
                                '0',
                          ) ??
                          0;

                      final quantity =
                          int.tryParse(item['quantity']?.toString() ?? '1') ??
                          1;

                      final itemId = int.tryParse(item['id'].toString());

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text('Rs. ${price.toStringAsFixed(2)}'),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: itemId == null || quantity <= 1
                                        ? null
                                        : () => changeQuantity(
                                            itemId,
                                            quantity - 1,
                                          ),
                                    icon: const Icon(Icons.remove_circle),
                                  ),
                                  Text('$quantity'),
                                  IconButton(
                                    onPressed: itemId == null
                                        ? null
                                        : () => changeQuantity(
                                            itemId,
                                            quantity + 1,
                                          ),
                                    icon: const Icon(Icons.add_circle),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    onPressed: itemId == null
                                        ? null
                                        : () => removeItem(itemId),
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                Container(
                  padding: const EdgeInsets.all(20),
                  color: Colors.white,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Rs. ${totalAmount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              color: Colors.deepOrange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            final order = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    CheckoutScreen(totalAmount: totalAmount),
                              ),
                            );

                            if (!context.mounted) return;

                            if (order != null) {
                              await loadCart();

                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Order placed successfully!'),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(16),
                          ),
                          child: const Text('PROCEED TO CHECKOUT'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
