
from rest_framework import viewsets
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.decorators import action
from rest_framework.response import Response

from .models import Restaurant
from .serializers import RestaurantSerializer
from accounts.permissions import IsRestaurantOwner


class RestaurantViewSet(viewsets.ModelViewSet):

    queryset = Restaurant.objects.filter(is_active=True)
    serializer_class = RestaurantSerializer

    def get_permissions(self):

        if self.action in ['list', 'retrieve']:
            return [AllowAny()]

        if self.action == 'my_restaurant':
            return [IsAuthenticated(), IsRestaurantOwner()]

        return [IsAuthenticated(), IsRestaurantOwner()]

    def get_queryset(self):

        if self.action in ['update', 'partial_update', 'destroy']:
            return Restaurant.objects.filter(owner=self.request.user)

        return Restaurant.objects.filter(is_active=True)

    @action(
        detail=False,
        methods=['get'],
        url_path='my',
        permission_classes=[IsAuthenticated, IsRestaurantOwner]
    )
    def my_restaurant(self, request):
        restaurant = Restaurant.objects.filter(
            owner=request.user
        ).first()

        if restaurant is None:
            return Response({
                'message': 'You have not created a restaurant yet.'
            }, status=404)

        serializer = self.get_serializer(restaurant)

        return Response(serializer.data)
