from rest_framework import serializers
from .models import Cart, CartItem


class CartItemSerializer(serializers.ModelSerializer):

    food_name = serializers.CharField(
        source='food_item.name',
        read_only=True
    )

    food_price = serializers.DecimalField(
        source='food_item.price',
        max_digits=10,
        decimal_places=2,
        read_only=True
    )

    total_price = serializers.SerializerMethodField()

    class Meta:
        model = CartItem
        fields = [
            'id',
            'food_item',
            'food_name',
            'food_price',
            'quantity',
            'total_price'
        ]

    def get_total_price(self, obj):
        return obj.food_item.price * obj.quantity


class CartSerializer(serializers.ModelSerializer):

    items = CartItemSerializer(many=True, read_only=True)

    total_amount = serializers.SerializerMethodField()

    class Meta:
        model = Cart
        fields = ['id', 'items', 'total_amount']

    def get_total_amount(self, obj):
        return sum(
            item.food_item.price * item.quantity
            for item in obj.items.select_related('food_item').all()
        )