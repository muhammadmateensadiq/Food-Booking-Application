import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import 'restaurant_details_screen.dart';
import 'cart_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<dynamic> restaurants = [];
  bool isLoading = true;
  String? errorMessage;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    loadRestaurants();
  }

  Future<void> loadRestaurants() async {
    try {
      final data = await ApiService.getRestaurants();

      if (!mounted) return;

      setState(() {
        restaurants = data;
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

  @override
  Widget build(BuildContext context) {
    final filteredRestaurants = restaurants.where((restaurant) {
      final name = (restaurant['name'] ?? '').toString().toLowerCase();
      final address = (restaurant['address'] ?? '').toString().toLowerCase();

      return name.contains(searchQuery) || address.contains(searchQuery);
    }).toList();
    return Scaffold(
      backgroundColor: Colors.grey[100],

      appBar: AppBar(
        title: const Text(
          'Food Ordering',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: 'My Profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CartScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'My Orders',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const OrdersScreen()),
              );
            },
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: loadRestaurants,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Discover Restaurants',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            const Text(
              'Find your favourite food',
              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 20),

            TextField(
              onChanged: (value) {
                setState(() {
                  searchQuery = value.toLowerCase().trim();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search restaurants...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Restaurants',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            if (isLoading)
              const Center(
                child: CircularProgressIndicator(color: Colors.deepOrange),
              )
            else if (errorMessage != null)
              Column(
                children: [
                  const Text('Could not load restaurants.'),
                  Text(errorMessage!, style: const TextStyle(fontSize: 12)),
                  ElevatedButton(
                    onPressed: loadRestaurants,
                    child: const Text('Try Again'),
                  ),
                ],
              )
            else if (filteredRestaurants.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No matching restaurants found.'),
                ),
              )
            else
              ...filteredRestaurants.map((restaurant) {
                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 15),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),

                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 65,
                        height: 65,
                        child:
                            restaurant['image_url'] != null &&
                                restaurant['image_url'].toString().isNotEmpty
                            ? Image.network(
                                restaurant['image_url'],
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: Colors.deepOrange,
                                    child: const Icon(
                                      Icons.restaurant,
                                      color: Colors.white,
                                    ),
                                  );
                                },
                              )
                            : Container(
                                color: Colors.deepOrange,
                                child: const Icon(
                                  Icons.restaurant,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),

                    title: Text(
                      restaurant['name'] ?? 'Restaurant',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),

                    subtitle: Text(restaurant['address'] ?? 'No address'),

                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),

                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RestaurantDetailsScreen(
                            restaurant: Map<String, dynamic>.from(restaurant),
                          ),
                        ),
                      );
                    },
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
