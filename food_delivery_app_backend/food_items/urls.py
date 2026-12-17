from rest_framework.routers import DefaultRouter
from .views import FoodItemViewSet, CategoryViewSet

router = DefaultRouter()

router.register('foods', FoodItemViewSet, basename='food')
router.register('categories', CategoryViewSet, basename='category')

urlpatterns = router.urls