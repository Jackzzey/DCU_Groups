from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import UserViewSet
from django.http import JsonResponse

router = DefaultRouter()
router.register(r'users', UserViewSet, basename='user')

def test_api(request):
    return JsonResponse({"message": "API is working!"})

urlpatterns = [
  path('', include(router.urls)),
  path('test/', test_api),
]
