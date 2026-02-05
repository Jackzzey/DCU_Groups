from rest_framework import viewsets, permissions, status
from rest_framework.response import Response
from rest_framework.decorators import action
from django_app.models import Group, Membership, GroupChat, Message
from django_app.serializers import (
    GroupSerializer,
    GroupChatSerializer,
    MessageSerializer,
)


class IsGroupMember(permissions.BasePermission):
    def has_object_permission(self, request, view, obj):
        if isinstance(obj, Group):
            group = obj
        elif isinstance(obj, GroupChat):
            group = obj.group
        elif isinstance(obj, Message):
            group = obj.chat.group
        else:
            return False

        return Membership.objects.filter(group=group, user=request.user).exists()


class GroupViewSet(viewsets.ModelViewSet):
    serializer_class = GroupSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Group.objects.filter(memberships__user=self.request.user).distinct()

    def perform_create(self, serializer):
        serializer.save()

    @action(detail=True, methods=["get"])
    def chat(self, request, pk=None):
        group = self.get_object()
        chat = group.chat
        serializer = GroupChatSerializer(chat)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def join(self, request, pk=None):
        group = self.get_object()

        Membership.objects.get_or_create(
            user=request.user,
            group=group,
            defaults={"role": Membership.ROLE_MEMBER},
        )

        return Response({"status": "joined"})


class MessageViewSet(viewsets.ModelViewSet):
    serializer_class = MessageSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        chat_id = self.request.query_params.get("chat")
        return Message.objects.filter(
            chat_id=chat_id, chat__group__memberships__user=self.request.user
        ).order_by("created_at")

    def perform_create(self, serializer):
        serializer.save()
