from rest_framework import viewsets, permissions, status
from rest_framework.response import Response
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from django_app.models import Group, Membership, GroupChat, Message, Category
from django_app.serializers import (
    GroupSerializer,
    GroupChatSerializer,
    MessageSerializer,
    CategorySerializer,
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


class IsGroupLeader(permissions.BasePermission):
    def has_object_permission(self, request, view, obj):
        if isinstance(obj, Group):
            group = obj
        else:
            return False

        return Membership.objects.filter(
            group=group, user=request.user, role=Membership.ROLE_LEADER
        ).exists()


class CategoryViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Category.objects.all()
    serializer_class = CategorySerializer
    permission_classes = [permissions.AllowAny]
    pagination_class = None


class GroupViewSet(viewsets.ModelViewSet):
    serializer_class = GroupSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        queryset = Group.objects.filter(memberships__user=self.request.user).distinct()
        user_groups = self.request.query_params.get("user_groups")
        if user_groups == "true":
            return queryset
            
        return queryset

    def perform_create(self, serializer):
        serializer.save()

    @action(
        detail=True,
        methods=["post"],
        permission_classes=[permissions.IsAuthenticated, IsGroupLeader],
    )
    def add_member(self, request, pk=None):
        group = self.get_object()
        user_id = request.data.get("user_id")

        if not user_id:
            return Response(
                {"error": "user_id is required"}, status=status.HTTP_400_BAD_REQUEST
            )

        try:
            from django_app.models.user_models import User

            user = User.objects.get(firebase_uid=user_id)
        except User.DoesNotExist:
            return Response(
                {"error": "User not found"}, status=status.HTTP_404_NOT_FOUND
            )

        if Membership.objects.filter(user=user, group=group).exists():
            return Response(
                {"error": "User is already a member"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        current_member_count = group.memberships.count()
        if current_member_count >= group.member_limit:
            return Response({"error": "Group full"}, status=status.HTTP_400_BAD_REQUEST)

        Membership.objects.create(user=user, group=group, role=Membership.ROLE_MEMBER)

        return Response(
            {"status": "member added", "user_id": user.firebase_uid},
            status=status.HTTP_201_CREATED,
        )

    @action(
        detail=True,
        methods=["post"],
        permission_classes=[permissions.IsAuthenticated, IsGroupLeader],
    )
    def remove_member(self, request, pk=None):
        group = self.get_object()
        user_id = request.data.get("user_id")

        if not user_id:
            return Response(
                {"error": "user_id is required"}, status=status.HTTP_400_BAD_REQUEST
            )

        try:
            from django_app.models.user_models import User

            user = User.objects.get(firebase_uid=user_id)
            membership = Membership.objects.get(user=user, group=group)

            if membership.role == Membership.ROLE_LEADER:
                return Response(
                    {"error": "Cannot remove leader"},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            membership.delete()
            return Response({"status": "member removed"})

        except (User.DoesNotExist, Membership.DoesNotExist):
            return Response(
                {"error": "Member not found"}, status=status.HTTP_404_NOT_FOUND
            )

    @action(
        detail=True, methods=["post"], permission_classes=[permissions.IsAuthenticated]
    )
    def leave_group(self, request, pk=None):
        group = self.get_object()
        try:
            membership = Membership.objects.get(user=request.user, group=group)
        except Membership.DoesNotExist:
            return Response(
                {"error": "Not a member"}, status=status.HTTP_400_BAD_REQUEST
            )

        is_leader = membership.role == Membership.ROLE_LEADER
        membership.delete()

        remaining_memberships = group.memberships.order_by("joined_at")

        if not remaining_memberships.exists():
            group.delete()
            return Response({"status": "Left group and group dissolved"})

        if is_leader:
            new_leader_membership = remaining_memberships.first()
            new_leader_membership.role = Membership.ROLE_LEADER
            new_leader_membership.save()

            group.leader = new_leader_membership.user
            group.save()

            return Response(
                {
                    "status": "Left group",
                    "new_leader": new_leader_membership.user.firebase_uid,
                }
            )

        return Response({"status": "Left group"})

    @action(
        detail=True,
        methods=["post"],
        permission_classes=[permissions.IsAuthenticated, IsGroupLeader],
    )
    def transfer_leadership(self, request, pk=None):
        group = self.get_object()
        new_leader_id = request.data.get("user_id")

        try:
            from django_app.models.user_models import User

            new_leader = User.objects.get(firebase_uid=new_leader_id)
            new_leader_membership = Membership.objects.get(user=new_leader, group=group)
            current_leader_membership = Membership.objects.get(
                user=request.user, group=group
            )

            current_leader_membership.role = Membership.ROLE_MEMBER
            current_leader_membership.save()

            new_leader_membership.role = Membership.ROLE_LEADER
            new_leader_membership.save()

            group.leader = new_leader
            group.save()

            return Response(
                {
                    "status": "leadership transferred",
                    "new_leader_id": new_leader.firebase_uid,
                }
            )

        except (User.DoesNotExist, Membership.DoesNotExist):
            return Response(
                {"error": "New leader must be a group member"},
                status=status.HTTP_400_BAD_REQUEST,
            )


class MessageViewSet(viewsets.ModelViewSet):
    serializer_class = MessageSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        queryset = (
            Message.objects.filter(chat__group__memberships__user=self.request.user)
            .select_related("sender")
            .order_by("created_at")
        )

        chat_id = self.request.query_params.get("chat")
        if chat_id:
            queryset = queryset.filter(chat_id=chat_id)

        return queryset

    def perform_create(self, serializer):
        serializer.save(sender=self.request.user)
