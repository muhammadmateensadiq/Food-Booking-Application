from django.urls import path

from .views import (
    CheckoutView,
    OrderHistoryView,
    OrderDetailView,
    RestaurantOrderView,
    UpdateOrderStatusView
)

urlpatterns = [

    path('checkout/', CheckoutView.as_view()),

    path('', OrderHistoryView.as_view()),

    path('<int:pk>/', OrderDetailView.as_view()),

    path('restaurant/', RestaurantOrderView.as_view()),

    path('<int:order_id>/status/', UpdateOrderStatusView.as_view()),

]