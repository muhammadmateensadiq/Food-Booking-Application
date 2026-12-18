from django.urls import path

from .views import (
    CartView,
    AddToCartView,
    UpdateCartView,
    RemoveCartItemView,
    ClearCartView
)

urlpatterns = [

    path('', CartView.as_view(), name='cart'),

    path('add/', AddToCartView.as_view(), name='add_to_cart'),

    path('update/<int:item_id>/', UpdateCartView.as_view()),

    path('remove/<int:item_id>/', RemoveCartItemView.as_view()),

    path('clear/', ClearCartView.as_view()),

]