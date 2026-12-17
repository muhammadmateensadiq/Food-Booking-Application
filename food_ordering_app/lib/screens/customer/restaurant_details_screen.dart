import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../storage/token_storage.dart';

class RestaurantDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> restaurant;

  const RestaurantDetailsScreen({super.key, required this.restaurant});

  @override
  State<RestaurantDetailsScreen> createState() =>
      _RestaurantDetailsScreenState();
}

class _RestaurantDetailsScreenState extends State<RestaurantDetailsScreen> {
  List<dynamic> foods = [];
  bool isLoading = true;
  String? errorMessage;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    loadFoods();
  }

  Future<void> loadFoods() async {
    try {
      final allFoods = await ApiService.getFoods();

      final restaurantId = widget.restaurant['id'].toString();

      // Show only foods belonging to this restaurant
      final restaurantFoods = allFoods.where((food) {
        return food['restaurant'].toString() == restaurantId;
      }).toList();

      if (!mounted) return;

      setState(() {
        foods = restaurantFoods;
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

  Future<void> addFoodToCart(int foodId) async {
    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      await ApiService.addToCart(token: token, foodId: foodId, quantity: 1);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Food added to cart!')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not add food: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = widget.restaurant;

    final filteredFoods = foods.where((food) {
      final name = (food['name'] ?? '').toString().toLowerCase();
      final description = (food['description'] ?? '').toString().toLowerCase();

      return name.contains(searchQuery) || description.contains(searchQuery);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.grey[100],

      appBar: AppBar(
        title: Text(restaurant['name'] ?? 'Restaurant'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),

      body: RefreshIndicator(
        onRefresh: loadFoods,

        child: ListView(
          padding: const EdgeInsets.all(16),

          children: [
            // Restaurant information
            Text(
              restaurant['name'] ?? 'Restaurant',
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              restaurant['description'] ?? 'Welcome!',
              style: const TextStyle(color: Colors.grey, fontSize: 15),
            ),

            const SizedBox(height: 8),

            Row(
              children: [
                const Icon(
                  Icons.location_on,
                  color: Colors.deepOrange,
                  size: 18,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(restaurant['address'] ?? 'Address unavailable'),
                ),
              ],
            ),

            const SizedBox(height: 25),

            const Text(
              'Food Menu',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            TextField(
              onChanged: (value) {
                setState(() {
                  searchQuery = value.toLowerCase().trim();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search food items...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 15),

            if (isLoading)
              const Center(
                child: CircularProgressIndicator(color: Colors.deepOrange),
              )
            else if (errorMessage != null)
              Column(
                children: [
                  const Text('Unable to load food items.'),
                  Text(errorMessage!, style: const TextStyle(fontSize: 12)),
                  ElevatedButton(
                    onPressed: loadFoods,
                    child: const Text('Try Again'),
                  ),
                ],
              )
            else if (filteredFoods.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(25),
                  child: Text('No matching food items found.'),
                ),
              )
            else
              ...filteredFoods.map((food) {
                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 15),

                  child: ListTile(
                    contentPadding: const EdgeInsets.all(15),

                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child:
                          food['image_url'] != null &&
                              food['image_url'].toString().isNotEmpty
                          ? Image.network(
                              food['image_url'].toString(),
                              width: 65,
                              height: 65,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  width: 65,
                                  height: 65,
                                  color: Colors.orange,
                                  child: const Icon(
                                    Icons.fastfood,
                                    color: Colors.white,
                                  ),
                                );
                              },
                            )
                          : Container(
                              width: 65,
                              height: 65,
                              color: Colors.orange,
                              child: const Icon(
                                Icons.fastfood,
                                color: Colors.white,
                              ),
                            ),
                    ),

                    title: Text(
                      food['name'] ?? 'Food Item',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),

                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 5),

                        Text(
                          food['description'] ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                        const SizedBox(height: 7),

                        Text(
                          'Rs. ${food['price'] ?? '0'}',
                          style: const TextStyle(
                            color: Colors.deepOrange,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                        if (food['is_available'] == false)
                          const Text(
                            'Currently unavailable',
                            style: TextStyle(color: Colors.red),
                          ),
                      ],
                    ),

                    trailing: ElevatedButton(
                      onPressed: food['is_available'] == false
                          ? null
                          : () {
                              addFoodToCart(int.parse(food['id'].toString()));
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('ADD'),
                    ),

                    onTap: () {
                      // Add to Cart feature comes next.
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
