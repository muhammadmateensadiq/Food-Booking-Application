from django.db import transaction
from django.shortcuts import get_object_or_404

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework import status

from .models import Cart, CartItem
from .serializers import CartSerializer

from food_items.models import FoodItem


class CartView(APIView):

    permission_classes = [IsAuthenticated]

    def get(self, request):

        cart, created = Cart.objects.get_or_create(
            user=request.user
        )

        serializer = CartSerializer(cart)

        return Response(serializer.data)


class AddToCartView(APIView):

    permission_classes = [IsAuthenticated]

    def post(self, request):

        food_id = request.data.get('food_item')
        quantity = request.data.get('quantity', 1)

        try:
            quantity = int(quantity)
            if quantity < 1:
                raise ValueError
        except (ValueError, TypeError):
            return Response(
                {'error': 'Quantity must be a positive integer'},
                status=status.HTTP_400_BAD_REQUEST
            )

        food = get_object_or_404(
            FoodItem,
            id=food_id,
            is_available=True,
            restaurant__is_active=True
        )

        with transaction.atomic():

            cart, created = Cart.objects.get_or_create(
                user=request.user
            )

            existing_items = CartItem.objects.filter(cart=cart)

            if existing_items.exists():
                current_restaurant = existing_items.first().food_item.restaurant_id

                if current_restaurant != food.restaurant_id:
                    return Response(
                        {
                            'error': 'You can only order from one restaurant at a time.'
                        },
                        status=status.HTTP_400_BAD_REQUEST
                    )

            cart_item, created = CartItem.objects.get_or_create(
                cart=cart,
                food_item=food,
                defaults={'quantity': quantity}
            )

            if not created:
                cart_item.quantity += quantity
                cart_item.save()

        return Response(
            {'message': 'Food added to cart successfully'},
            status=status.HTTP_201_CREATED
        )


class UpdateCartView(APIView):

    permission_classes = [IsAuthenticated]

    def patch(self, request, item_id):

        quantity = request.data.get('quantity')

        try:
            quantity = int(quantity)
            if quantity < 1:
                raise ValueError
        except (ValueError, TypeError):
            return Response(
                {'error': 'Quantity must be a positive integer'},
                status=status.HTTP_400_BAD_REQUEST
            )

        cart = get_object_or_404(
            Cart,
            user=request.user
        )

        item = get_object_or_404(
            CartItem,
            id=item_id,
            cart=cart
        )

        if not item.food_item.is_available:
            return Response(
                {'error': 'This food item is unavailable'},
                status=status.HTTP_400_BAD_REQUEST
            )

        item.quantity = quantity
        item.save()

        return Response({'message': 'Cart updated successfully'})


class RemoveCartItemView(APIView):

    permission_classes = [IsAuthenticated]

    def delete(self, request, item_id):

        cart = get_object_or_404(
            Cart,
            user=request.user
        )

        item = get_object_or_404(
            CartItem,
            id=item_id,
            cart=cart
        )

        item.delete()

        return Response(
            {'message': 'Item removed successfully'}
        )


class ClearCartView(APIView):

    permission_classes = [IsAuthenticated]

    def delete(self, request):

        cart = get_object_or_404(
            Cart,
            user=request.user
        )

        cart.items.all().delete()

        return Response(
            {'message': 'Cart cleared successfully'}
        )