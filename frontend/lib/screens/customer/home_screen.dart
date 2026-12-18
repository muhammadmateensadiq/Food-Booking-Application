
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
  List<dynamic> foods = [];
  List<dynamic> restaurants = [];

  bool isLoading = true;
  String? errorMessage;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    loadFoods();
  }

  // LOAD FOOD AND RESTAURANT DATA
  Future<void> loadFoods() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final foodData = await ApiService.getFoods();

      List<dynamic> restaurantData = [];

      // Restaurant data is loaded only for food-item navigation.
      // A restaurant API error should not prevent food from displaying.
      try {
        restaurantData = await ApiService.getRestaurants();
      } catch (_) {}

      if (!mounted) return;

      setState(() {
        foods = foodData;
        restaurants = restaurantData;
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

  // FIND RESTAURANT FOR A FOOD ITEM
  Map<String, dynamic>? findRestaurant(dynamic restaurantId) {
    for (final restaurant in restaurants) {
      if (restaurant['id'].toString() ==
          restaurantId.toString()) {
        return Map<String, dynamic>.from(restaurant);
      }
    }

    return null;
  }

  // EMPTY STATE
  Widget emptyState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.deepOrange.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 42,
              color: Colors.deepOrange,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: loadFoods,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepOrange,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // FOOD IMAGE
  Widget foodImage(String imageUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 105,
        height: 105,
        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return foodPlaceholder();
                },
              )
            : foodPlaceholder(),
      ),
    );
  }

  Widget foodPlaceholder() {
    return Container(
      color: Colors.orange.shade100,
      child: const Icon(
        Icons.fastfood,
        size: 40,
        color: Colors.deepOrange,
      ),
    );
  }

  // FOOD CARD
  Widget foodCard(dynamic food) {
    final imageUrl = food['image_url']?.toString() ?? '';

    final restaurant = findRestaurant(food['restaurant']);

    final restaurantName =
        food['restaurant_name'] ??
        restaurant?['name'] ??
        'Restaurant';

    return Card(
      elevation: 1,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (restaurant != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RestaurantDetailsScreen(
                  restaurant: restaurant,
                ),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Restaurant details are unavailable.',
                ),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              foodImage(imageUrl),

              const SizedBox(width: 15),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food['name'] ?? 'Food Item',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 7),

                    Row(
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 15,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            restaurantName.toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    Text(
                      'Rs. ${food['price'] ?? '0'}',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.deepOrange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.deepOrange,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredFoods = foods.where((food) {
      final name =
          (food['name'] ?? '').toString().toLowerCase();

      final description =
          (food['description'] ?? '').toString().toLowerCase();

      final category =
          (food['category_name'] ?? '').toString().toLowerCase();

      return name.contains(searchQuery) ||
          description.contains(searchQuery) ||
          category.contains(searchQuery);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.grey.shade100,

      appBar: AppBar(
        title: const Text(
          'Food Ordering',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'My Profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
              );
            },
          ),

          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            tooltip: 'My Cart',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CartScreen(),
                ),
              );
            },
          ),

          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'My Orders',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const OrdersScreen(),
                ),
              );
            },
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: loadFoods,
        color: Colors.deepOrange,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 5),

            const Text(
              'Discover Delicious Food!',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 7),

            Text(
              'Find your favourite meals and order them easily.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),

            const SizedBox(height: 22),

            // FOOD SEARCH
            TextField(
              onChanged: (value) {
                setState(() {
                  searchQuery = value.trim().toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search pizza, burger, biryani...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: Colors.deepOrange,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          setState(() {
                            searchQuery = '';
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 17,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 25),

            // FOOD HEADING
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Explore Food',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                if (!isLoading && errorMessage == null)
                  Text(
                    '${filteredFoods.length} items',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // LOADING
            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(45),
                child: Center(
                  child: CircularProgressIndicator(
                    color: Colors.deepOrange,
                  ),
                ),
              )

            // ERROR
            else if (errorMessage != null)
              emptyState(
                icon: Icons.cloud_off,
                title: 'Unable to Load Food',
                message: 'Please try again.\n$errorMessage',
              )

            // EMPTY FOOD LIST
            else if (foods.isEmpty)
              emptyState(
                icon: Icons.restaurant_menu,
                title: 'No Food Available Yet',
                message:
                    'There are no food items available right now. Please check again later.',
              )

            // NO SEARCH RESULTS
            else if (filteredFoods.isEmpty)
              emptyState(
                icon: Icons.search_off,
                title: 'No Food Found',
                message:
                    'We could not find any matching food. Try another name or category.',
              )

            // FOOD LIST
            else
              ...filteredFoods.map(foodCard),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
