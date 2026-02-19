from django.urls import path, include, re_path
from rest_framework.routers import DefaultRouter
from django.http import JsonResponse
from django_app.views import *
from django_app.views.block_views import block_save_grouping_settings
from django_app.consumers import *


router = DefaultRouter()
router.register(r"users", UserViewSet, basename="user")
router.register(r"groups", GroupViewSet, basename="groups")
router.register(r"groupings", GroupingViewSet, basename="groupings")
router.register(r"categories", CategoryViewSet, basename="category")
router.register(r"messages", MessageViewSet, basename="messages")
router.register(r'friend-requests', FriendRequestViewSet, basename='friend-request')
router.register(r'calendar-events', CalendarEventViewSet, basename='calendar-event')
router.register(r'group-join-requests', GroupJoinRequestViewSet, basename='group-join-request')
router.register(r'group-invitations', GroupInvitationViewSet, basename='group-invitation')


def test_api(request):
    return JsonResponse({"message": "API is working!"})


urlpatterns = [
    path("", include(router.urls)),
    path("test/", test_api),
    path("block/groupings/settings/", block_save_grouping_settings),
]

websocket_urlpatterns = [
    re_path(r'ws/chat/(?P<chat_id>\w+)/$', ChatConsumer.as_asgi()),
]
