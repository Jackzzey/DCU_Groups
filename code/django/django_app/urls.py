from django.urls import path, include
from rest_framework.routers import DefaultRouter
from django.http import JsonResponse
from django_app.views.student_sync import sync_students_view
from .views import UserViewSet, sync_students_view  
router = DefaultRouter()
router.register(r'users', UserViewSet, basename='user')

def test_api(request):
    return JsonResponse({"message": "API is working!"})

urlpatterns = [
  path('', include(router.urls)),
  path('test/', test_api),
  path('student-sync/', sync_students_view, name='student_sync_endpoint'),
]
