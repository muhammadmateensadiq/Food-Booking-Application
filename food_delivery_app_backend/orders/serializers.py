from rest_framework import serializers
from .models import Order, OrderItem


class OrderItemSerializer(serializers.ModelSerializer):

    class Meta:
        model = OrderItem
        fields = [
            'id',
            'food_item',
            'food_name',
            'quantity',
            'price'
        ]


class OrderSerializer(serializers.ModelSerializer):

    items = OrderItemSerializer(many=True, read_only=True)
    restaurant_name = serializers.CharField(
        source='restaurant.name',
        read_only=True
    )

    class Meta:
        model = Order
        fields = [
            'id',
            'restaurant',
            'restaurant_name',
            'delivery_address',
            'total_amount',
            'payment_method',
            'payment_status',
            'status',
            'created_at',
            'items'
        ]