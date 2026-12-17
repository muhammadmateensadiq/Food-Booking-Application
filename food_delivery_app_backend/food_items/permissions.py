from rest_framework.permissions import BasePermission


class IsFoodOwner(BasePermission):

    def has_permission(self, request, view):
        return (
            request.user.is_authenticated
            and request.user.role == 'restaurant_owner'
        )

    def has_object_permission(self, request, view, obj):
        return obj.restaurant.owner == request.user