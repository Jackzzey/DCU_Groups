from rest_framework import viewsets, permissions, status
from rest_framework.response import Response
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError, PermissionDenied
from django.shortcuts import get_object_or_404
from django.db import transaction
from django_app.models import (
    Group,
    Membership,
    GroupChat,
    Message,
    Category,
    Grouping,
    GroupingSettings,
)
from django_app.serializers import (
    GroupSerializer,
    GroupChatSerializer,
    MessageSerializer,
    CategorySerializer,
    GroupingSerializer,
    GroupingSettingsSerializer,
    GroupingCreateUpdateSerializer,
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


class IsTeacher(permissions.BasePermission):
    def has_permission(self, request, view):
        return (
            request.user.is_authenticated
            and hasattr(request.user, "is_teacher")
            and request.user.is_teacher
        )

    def has_object_permission(self, request, view, obj):
        if isinstance(obj, Grouping):
            grouping = obj
        elif isinstance(obj, GroupingSettings):
            grouping = obj.grouping
        else:
            return False

        return request.user.is_authenticated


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
    
    @action(detail=True, methods=["get"], url_path="chat")
    def get_chat(self, request, pk=None):
        group = self.get_object()
        
        try:
            chat = GroupChat.objects.get(group=group)
            serializer = GroupChatSerializer(chat)
            return Response(serializer.data, status=status.HTTP_200_OK)
        except GroupChat.DoesNotExist:
            return Response(
                {"error": "Chat not found for this group"},
                status=status.HTTP_404_NOT_FOUND
            )
    
    @action(detail=True, methods=["get"], url_path="chat/messages")
    def get_chat_messages(self, request, pk=None):
        group = self.get_object()
        
        try:
            chat = GroupChat.objects.get(group=group)
        except GroupChat.DoesNotExist:
            return Response(
                {"error": "Chat not found for this group"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        limit = int(request.query_params.get('limit', 50))
        offset = int(request.query_params.get('offset', 0))
        
        limit = min(limit, 100)
        
        messages = chat.messages.select_related('sender').order_by('-created_at')[offset:offset+limit]
        
        serializer = MessageSerializer(messages, many=True)
        
        return Response({
            'chat_id': chat.id,
            'group_id': group.id,
            'group_name': group.name,
            'messages': serializer.data,
            'has_more': chat.messages.count() > (offset + limit)
        }, status=status.HTTP_200_OK)
    
    @action(detail=True, methods=["post"], url_path="chat/messages")
    def send_chat_message(self, request, pk=None):
        group = self.get_object()
        content = request.data.get('content')
        
        if not content or not content.strip():
            return Response(
                {'error': 'Message content is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        try:
            chat = GroupChat.objects.get(group=group)
        except GroupChat.DoesNotExist:
            return Response(
                {"error": "Chat not found for this group"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        message = Message.objects.create(
            chat=chat,
            sender=request.user,
            content=content.strip()
        )
        
        serializer = MessageSerializer(message)
        
        return Response(serializer.data, status=status.HTTP_201_CREATED)


class GroupChatViewSet(viewsets.ReadOnlyModelViewSet):
    serializer_class = GroupChatSerializer
    permission_classes = [permissions.IsAuthenticated, IsGroupMember]
    
    def get_queryset(self):
        return GroupChat.objects.filter(
            group__memberships__user=self.request.user
        ).select_related('group').distinct()
    
    @action(detail=True, methods=["get"], url_path="messages")
    def list_messages(self, request, pk=None):
        chat = self.get_object()
        
        limit = int(request.query_params.get('limit', 50))
        offset = int(request.query_params.get('offset', 0))
        
        limit = min(limit, 100)
        
        messages = chat.messages.select_related('sender').order_by('-created_at')[offset:offset+limit]
        
        serializer = MessageSerializer(messages, many=True)
        
        return Response({
            'chat_id': chat.id,
            'group_id': chat.group.id,
            'group_name': chat.group.name,
            'messages': serializer.data,
            'has_more': chat.messages.count() > (offset + limit)
        }, status=status.HTTP_200_OK)
    
    @action(detail=True, methods=["post"], url_path="messages")
    def send_message(self, request, pk=None):
        chat = self.get_object()
        content = request.data.get('content')
        
        if not content or not content.strip():
            return Response(
                {'error': 'Message content is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        if not Membership.objects.filter(
            user=request.user, 
            group=chat.group
        ).exists():
            return Response(
                {'error': 'You are not a member of this group'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        message = Message.objects.create(
            chat=chat,
            sender=request.user,
            content=content.strip()
        )
        
        serializer = MessageSerializer(message)
        
        return Response(serializer.data, status=status.HTTP_201_CREATED)
    
    @action(detail=False, methods=["get"], url_path="by-group/(?P<group_id>[^/.]+)")
    def by_group(self, request, group_id=None):
        try:
            group = Group.objects.get(id=group_id)
            
            if not Membership.objects.filter(
                user=request.user, 
                group=group
            ).exists():
                return Response(
                    {'error': 'You are not a member of this group'},
                    status=status.HTTP_403_FORBIDDEN
                )
            
            chat = get_object_or_404(GroupChat, group=group)
            serializer = self.get_serializer(chat)
            
            return Response(serializer.data, status=status.HTTP_200_OK)
            
        except Group.DoesNotExist:
            return Response(
                {'error': 'Group not found'},
                status=status.HTTP_404_NOT_FOUND
            )


class MessageViewSet(viewsets.ModelViewSet):
    serializer_class = MessageSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        queryset = (
            Message.objects.filter(chat__group__memberships__user=self.request.user)
            .select_related("sender", "chat__group")
            .order_by("-created_at")
        )

        chat_id = self.request.query_params.get("chat")
        if chat_id:
            queryset = queryset.filter(chat_id=chat_id)

        return queryset

    def perform_create(self, serializer):
        chat = serializer.validated_data['chat']
        
        if not Membership.objects.filter(
            user=self.request.user,
            group=chat.group
        ).exists():
            raise PermissionDenied('You are not a member of this group')
        
        serializer.save(sender=self.request.user)
    
    @action(detail=True, methods=["delete"])
    def delete_message(self, request, pk=None):
        message = self.get_object()
        
        if message.sender != request.user:
            return Response(
                {'error': 'You can only delete your own messages'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        message.delete()
        
        return Response(
            {'status': 'Message deleted'},
            status=status.HTTP_204_NO_CONTENT
        )


class GroupingViewSet(viewsets.ModelViewSet):
    serializer_class = GroupingSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        queryset = Grouping.objects.select_related("settings").prefetch_related(
            "groups"
        )

        assignment_id = self.request.query_params.get("assignment_id")
        if assignment_id:
            queryset = queryset.filter(assignment_id=assignment_id)

        return queryset

    @action(
        detail=False, methods=["get"], url_path="assignment/(?P<assignment_id>[^/.]+)"
    )
    def by_assignment(self, request, assignment_id=None):
        try:
            grouping = Grouping.objects.select_related("settings").get(
                assignment_id=assignment_id
            )

            return Response(
                {
                    "grouping_id": grouping.id,
                    "assignment_id": grouping.assignment_id,
                    "settings": (
                        GroupingSettingsSerializer(grouping.settings).data
                        if hasattr(grouping, "settings")
                        else None
                    ),
                },
                status=status.HTTP_200_OK,
            )

        except Grouping.DoesNotExist:
            return Response(
                {
                    "grouping_id": None,
                    "assignment_id": int(assignment_id),
                    "settings": None,
                    "message": "No grouping found for this assignment",
                },
                status=status.HTTP_200_OK,
            )

        except Exception as e:
            return Response(
                {"error": str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

    @action(detail=False, methods=["post"], url_path="settings")
    def save_settings(self, request):
        serializer = GroupingCreateUpdateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        validated_data = serializer.validated_data
        assignment_id = validated_data["assignment_id"]
        grouping_id = validated_data.get("grouping_id")
        settings_data = validated_data["settings"]

        try:
            with transaction.atomic():
                if grouping_id:
                    grouping = get_object_or_404(Grouping, id=grouping_id)
                    grouping.assignment_id = assignment_id
                    grouping.save()
                else:
                    grouping, created = Grouping.objects.get_or_create(
                        assignment_id=assignment_id,
                        defaults={"assignment_id": assignment_id},
                    )

                if hasattr(grouping, "settings"):
                    settings = grouping.settings
                    settings_serializer = GroupingSettingsSerializer(
                        settings, data=settings_data, partial=True
                    )
                    settings_serializer.is_valid(raise_exception=True)
                    settings = settings_serializer.save()
                else:
                    settings_serializer = GroupingSettingsSerializer(data=settings_data)
                    settings_serializer.is_valid(raise_exception=True)
                    settings = settings_serializer.save(grouping=grouping)

                return Response(
                    {
                        "grouping_id": grouping.id,
                        "assignment_id": grouping.assignment_id,
                        "settings": GroupingSettingsSerializer(settings).data,
                        "message": "Settings saved successfully",
                    },
                    status=status.HTTP_200_OK,
                )

        except Grouping.DoesNotExist:
            return Response({"error": "Grouping not found"}, status=status.HTTP_404_NOT_FOUND)
        except Exception as e:
            return Response({"error": str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

    @action(detail=True, methods=["post"], url_path="add-group")
    def add_group(self, request, pk=None):
        grouping = self.get_object()
        group_id = request.data.get("group_id")

        if not group_id:
            return Response(
                {"error": "group_id is required"}, status=status.HTTP_400_BAD_REQUEST
            )

        try:
            from django_app.models import Group

            group = Group.objects.get(id=group_id)

            if grouping.groups.filter(id=group_id).exists():
                return Response(
                    {"error": "Group already in grouping"},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            grouping.groups.add(group)

            return Response(
                {"status": "group added", "group_id": group.id},
                status=status.HTTP_200_OK,
            )

        except Group.DoesNotExist:
            return Response(
                {"error": "Group not found"}, status=status.HTTP_404_NOT_FOUND
            )

    @action(detail=True, methods=["post"], url_path="remove-group")
    def remove_group(self, request, pk=None):
        grouping = self.get_object()
        group_id = request.data.get("group_id")

        if not group_id:
            return Response(
                {"error": "group_id is required"}, status=status.HTTP_400_BAD_REQUEST
            )

        try:
            from django_app.models import Group

            group = Group.objects.get(id=group_id)

            if not grouping.groups.filter(id=group_id).exists():
                return Response(
                    {"error": "Group not in grouping"},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            grouping.groups.remove(group)

            return Response(
                {"status": "group removed", "group_id": group.id},
                status=status.HTTP_200_OK,
            )

        except Group.DoesNotExist:
            return Response(
                {"error": "Group not found"}, status=status.HTTP_404_NOT_FOUND
            )

    @action(detail=True, methods=["get"], url_path="groups")
    def list_groups(self, request, pk=None):
        grouping = self.get_object()

        from django_app.serializers import GroupSerializer

        groups = grouping.groups.all()
        serializer = GroupSerializer(groups, many=True)

        return Response(
            {
                "grouping_id": grouping.id,
                "assignment_id": grouping.assignment_id,
                "groups": serializer.data,
                "group_count": groups.count(),
            },
            status=status.HTTP_200_OK,
        )