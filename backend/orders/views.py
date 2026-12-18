from django.db import transaction
from django.shortcuts import get_object_or_404

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework import status

from cart.models import Cart
from .models import Order, OrderItem
from .serializers import OrderSerializer


class CheckoutView(APIView):

    permission_classes = [IsAuthenticated]

    def post(self, request):

        delivery_address = request.data.get('delivery_address')

        if not delivery_address or not delivery_address.strip():
            return Response(
                {'error': 'Delivery address is required'},
                status=status.HTTP_400_BAD_REQUEST
            )

        cart = get_object_or_404(
            Cart,
            user=request.user
        )

        with transaction.atomic():

            cart_items = list(
                cart.items.select_related(
                    'food_item',
                    'food_item__restaurant'
                ).all()
            )

            if not cart_items:
                return Response(
                    {'error': 'Your cart is empty'},
                    status=status.HTTP_400_BAD_REQUEST
                )

            restaurant = cart_items[0].food_item.restaurant

            if not restaurant.is_active:
                return Response(
                    {'error': 'Restaurant is currently unavailable'},
                    status=status.HTTP_400_BAD_REQUEST
                )

            total_amount = 0

            for item in cart_items:

                food = item.food_item

                if (
                    food.restaurant_id != restaurant.id
                    or not food.is_available
                ):
                    return Response(
                        {'error': 'One or more food items are unavailable'},
                        status=status.HTTP_400_BAD_REQUEST
                    )

                total_amount += food.price * item.quantity

            order = Order.objects.create(
                user=request.user,
                restaurant=restaurant,
                delivery_address=delivery_address.strip(),
                total_amount=total_amount,
                payment_method='COD',
                payment_status='unpaid',
                status='pending'
            )

            for item in cart_items:

                OrderItem.objects.create(
                    order=order,
                    food_item=item.food_item,
                    food_name=item.food_item.name,
                    quantity=item.quantity,
                    price=item.food_item.price
                )

            cart.items.all().delete()

        serializer = OrderSerializer(order)

        return Response(
            {
                'message': 'Order placed successfully',
                'order': serializer.data
            },
            status=status.HTTP_201_CREATED
        )


from rest_framework import generics


class OrderHistoryView(generics.ListAPIView):

    serializer_class = OrderSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):

        return Order.objects.filter(
            user=self.request.user
        ).prefetch_related('items').order_by('-created_at')


class OrderDetailView(generics.RetrieveAPIView):

    serializer_class = OrderSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):

        return Order.objects.filter(
            user=self.request.user
        ).prefetch_related('items')


from accounts.permissions import IsRestaurantOwner


class RestaurantOrderView(generics.ListAPIView):

    serializer_class = OrderSerializer
    permission_classes = [
        IsAuthenticated,
        IsRestaurantOwner
    ]

    def get_queryset(self):

        return Order.objects.filter(
            restaurant__owner=self.request.user
        ).prefetch_related('items').order_by('-created_at')



class UpdateOrderStatusView(APIView):

    permission_classes = [
        IsAuthenticated,
        IsRestaurantOwner
    ]

    def patch(self, request, order_id):

        order = get_object_or_404(
            Order,
            id=order_id,
            restaurant__owner=request.user
        )

        new_status = request.data.get('status')

        # Pending orders can be accepted or rejected.
        if order.status == 'pending':
            allowed_statuses = ['accepted', 'rejected']

        # Accepted orders can be completed.
        elif order.status == 'accepted':
            allowed_statuses = ['completed']

        else:
            allowed_statuses = []

        if new_status not in allowed_statuses:
            return Response(
                {'error': 'Invalid order status transition'},
                status=status.HTTP_400_BAD_REQUEST
            )

        order.status = new_status
        order.save()

        return Response({
            'message': 'Order status updated successfully',
            'status': order.status
        })

