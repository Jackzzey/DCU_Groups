from django.urls import path, include
from rest_framework.routers import DefaultRouter
from django.http import JsonResponse
from .views.student_sync import sync_students_view
from .views import UserViewSet, GroupViewSet, MessageViewSet, CategoryViewSet

"""
This registers resk endpoints using the django REST framework's DefaultRouter.
Exposes CRUD endpoints for users, groups, categories and messages.
Includes utility endpoints /test /student sync
/test for api health checks
/student-sync for synchronisings student from moodle
"""
router = DefaultRouter()
router.register(r"users", UserViewSet, basename="user")
router.register(r"groups", GroupViewSet, basename="groups")
router.register(r"categories", CategoryViewSet, basename="category")
router.register(r"messages", MessageViewSet, basename="messages")

def test_api(request):
    return JsonResponse({"message": "API is working!"})


urlpatterns = [
    path("", include(router.urls)),
    path("test/", test_api),
    path("student-sync/", sync_students_view, name="student_sync_endpoint"),
]
