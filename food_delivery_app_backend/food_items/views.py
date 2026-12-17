from rest_framework import viewsets
from rest_framework.permissions import AllowAny, IsAuthenticated

from .models import FoodItem, Category
from .serializers import FoodItemSerializer, CategorySerializer
from .permissions import IsFoodOwner


class FoodItemViewSet(viewsets.ModelViewSet):

    queryset = FoodItem.objects.all()
    serializer_class = FoodItemSerializer

    def get_permissions(self):

        if self.action in ['list', 'retrieve']:
            return [AllowAny()]

        return [IsAuthenticated(), IsFoodOwner()]

    
    def get_queryset(self):

        if self.action in ['update', 'partial_update', 'destroy']:
            return FoodItem.objects.filter(
                restaurant__owner=self.request.user
            )

        if self.request.user.is_authenticated and self.request.user.role == 'restaurant_owner':
            queryset = FoodItem.objects.filter(
                restaurant__owner=self.request.user
            )
        else:
            queryset = FoodItem.objects.filter(
                is_available=True,
                restaurant__is_active=True
            )

        restaurant_id = self.request.query_params.get('restaurant')

        if restaurant_id:
            queryset = queryset.filter(restaurant_id=restaurant_id)

        return queryset

class CategoryViewSet(viewsets.ReadOnlyModelViewSet):

    queryset = Category.objects.all()
    serializer_class = CategorySerializer
    permission_classes = [AllowAny]