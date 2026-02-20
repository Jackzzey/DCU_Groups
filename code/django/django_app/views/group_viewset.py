from rest_framework import viewsets, permissions, status
from rest_framework.response import Response
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError, PermissionDenied
from math import ceil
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
from django_app.services.group_assignment_service import (
    auto_generate_django_groups,
    initialize_grouping_with_empty_groups,
    find_best_group_for_user,
    assign_user_to_group,
    push_grouping_to_moodle,
    sync_grouping_to_moodle,
    sync_moodle_members_to_groups,
    force_group_all_users,
    auto_group_past_deadline_groupings,
)

from moodle_integration.services.moodle_user_and_courses import(
    get_course_enrollment_count,
    get_is_teacher,
)
import logging

logger = logging.getLogger(__name__)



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
        if not request.user.is_authenticated or not request.user.moodle_id:
            return False

        course_id = request.data.get("course_id") or request.query_params.get("course_id")
        if course_id:
            return get_is_teacher(request.user.moodle_id, int(course_id))

        return True

    def has_object_permission(self, request, view, obj):
        if not request.user.is_authenticated or not request.user.moodle_id:
            return False

        if isinstance(obj, Grouping):
            grouping = obj
        elif isinstance(obj, GroupingSettings):
            grouping = obj.grouping
        else:
            return False

        if not grouping.course_id:
            return False

        return get_is_teacher(request.user.moodle_id, grouping.course_id)


class CategoryViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Category.objects.all()
    serializer_class = CategorySerializer
    permission_classes = [permissions.AllowAny]
    pagination_class = None


class GroupViewSet(viewsets.ModelViewSet):
    serializer_class = GroupSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        queryset = Group.objects.filter(
            memberships__user=self.request.user
        ).distinct()

        user_groups = self.request.query_params.get("user_groups")
        if user_groups == "true":
            return queryset

        return queryset

    def perform_create(self, serializer):
        serializer.save()

    @action(
        detail=False,
        methods=["get"],
        permission_classes=[permissions.IsAuthenticated],
    )
    def discover(self, request):
        queryset = Group.objects.exclude(type=Group.TYPE_ACADEMIC)

        search = request.query_params.get('search')
        if search:
            queryset = queryset.filter(name__icontains=search)

        categories = request.query_params.get('categories')
        if categories:
            category_ids = [int(id.strip()) for id in categories.split(',') if id.strip().isdigit()]
            if category_ids:
                queryset = queryset.filter(categories__id__in=category_ids).distinct()

        group_type = request.query_params.get('type')
        valid_types = {Group.TYPE_REGULAR, Group.TYPE_CLUB_SOCIETY}
        if group_type and group_type in valid_types:
            queryset = queryset.filter(type=group_type)

        queryset = queryset.order_by('-created_at')

        serializer = self.get_serializer(queryset, many=True)
        return Response(serializer.data)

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
        
        chat, created = GroupChat.objects.get_or_create(group=group)
        
        if created:
            import logging
            logger = logging.getLogger(__name__)
            logger.info(f"Auto-created chat for group {group.id} ({group.name})")
        
        serializer = GroupChatSerializer(chat)
        return Response(serializer.data, status=status.HTTP_200_OK)
    
    @action(detail=True, methods=["get"], url_path="chat/messages")
    def get_chat_messages(self, request, pk=None):
        group = self.get_object()
        
        chat, created = GroupChat.objects.get_or_create(group=group)
        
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

    @action(detail=True, methods=["post"], url_path="chat/messages/send")
    def send_chat_message(self, request, pk=None):
        group = self.get_object()
        content = request.data.get('content')
        
        if not content or not content.strip():
            return Response(
                {'error': 'Message content is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        chat, created = GroupChat.objects.get_or_create(group=group)
        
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
        detail=False,
        methods=["get"],
        url_path="assignment/(?P<assignment_id>[^/.]+)",
    )
    def by_assignment(self, request, assignment_id=None):
        logger.info(
            "Grouping fetch requested, assignment_id=%s, user=%s",
            assignment_id,
            request.user,
        )

        try:
            assignment_id = int(assignment_id)
            course_id_param = request.query_params.get('course_id')

            with transaction.atomic():
                grouping, created = Grouping.objects.get_or_create(
                    assignment_id=assignment_id,
                    defaults={"is_initialized": False},
                )

                if course_id_param and not grouping.course_id:
                    grouping.course_id = int(course_id_param)
                    grouping.save(update_fields=['course_id'])

                if not hasattr(grouping, "settings"):
                    GroupingSettings.objects.create(grouping=grouping)

                settings = grouping.settings

                existing_groups = grouping.groups.count()

                if grouping.course_id:
                    total_students = get_course_enrollment_count(grouping.course_id)
                else:
                    total_students = 0

                if total_students == 0:
                    required_groups = 1
                else:
                    required_groups = ceil(
                        total_students / settings.max_group_size
                    )

                logger.info(
                    "Group sync check, grouping_id=%s, students=%s, existing=%s, required=%s",
                    grouping.id,
                    total_students,
                    existing_groups,
                    required_groups,
                )

                if existing_groups < required_groups:
                    for i in range(existing_groups, required_groups):
                        group = Group.objects.create(
                            name=f"Group {i + 1}",
                            type=Group.TYPE_ACADEMIC,
                            member_limit=settings.max_group_size,
                        )

                        GroupChat.objects.create(group=group)
                        grouping.groups.add(group)

                        logger.info(
                            "Created group, group_id=%s, name=%s",
                            group.id,
                            group.name,
                        )

                groups = grouping.groups.prefetch_related(
                    "memberships__user"
                )

            return Response(
                {
                    "grouping_id": grouping.id,
                    "assignment_id": grouping.assignment_id,
                    "settings": GroupingSettingsSerializer(
                        grouping.settings
                    ).data,
                    "groups": GroupSerializer(groups, many=True).data,
                    "group_count": groups.count(),
                    "is_initialized": grouping.is_initialized,
                    "course_id": grouping.course_id,
                },
                status=status.HTTP_200_OK,
            )

        except Exception as e:
            logger.exception(
                "Error during grouping sync, assignment_id=%s, error=%s",
                assignment_id,
                str(e),
            )
            return Response(
                {"error": str(e)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )


    @action(detail=False, methods=["post"], url_path="settings", permission_classes=[permissions.IsAuthenticated, IsTeacher])
    def save_settings(self, request):
        serializer = GroupingCreateUpdateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        validated_data = serializer.validated_data
        assignment_id = validated_data["assignment_id"]
        grouping_id = validated_data.get("grouping_id")
        settings_data = validated_data["settings"]
        course_id = request.data.get("course_id")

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

                if course_id and not grouping.course_id:
                    grouping.course_id = int(course_id)
                    grouping.save(update_fields=['course_id'])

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

                groups_result = None
                if course_id:
                    groups_result = auto_generate_django_groups(
                        grouping_id=grouping.id,
                        course_id=course_id
                    )

                response_data = {
                    "grouping_id": grouping.id,
                    "assignment_id": grouping.assignment_id,
                    "settings": GroupingSettingsSerializer(settings).data,
                    "message": "Settings saved successfully",
                }

                if groups_result:
                    response_data["groups_generated"] = groups_result.get('groups_created', 0)
                    response_data["groups"] = groups_result.get('groups', [])

                return Response(response_data, status=status.HTTP_200_OK)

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

    @action(
        detail=True,
        methods=["post"],
        url_path="initialize-groups",
        permission_classes=[permissions.IsAuthenticated, IsTeacher]
    )
    def initialize_groups(self, request, pk=None):
        grouping = self.get_object()
        course_id = request.data.get('course_id')
        assignment_id = request.data.get('assignment_id')
        grouping_name = request.data.get('grouping_name')

        if not course_id:
            return Response(
                {'error': 'course_id is required'},
                status=status.HTTP_400_BAD_REQUEST
            )

        if not assignment_id:
            return Response(
                {'error': 'assignment_id is required'},
                status=status.HTTP_400_BAD_REQUEST
            )

        result = initialize_grouping_with_empty_groups(
            grouping_id=grouping.id,
            course_id=course_id,
            assignment_id=assignment_id,
            grouping_name=grouping_name
        )

        if result['success']:
            return Response(result, status=status.HTTP_200_OK)
        else:
            return Response(result, status=status.HTTP_400_BAD_REQUEST)

    @action(
        detail=True,
        methods=["post"],
        url_path="auto-assign",
        permission_classes=[permissions.IsAuthenticated]
    )
    def auto_assign_user(self, request, pk=None):
        import logging
        logger = logging.getLogger(__name__)
        
        grouping = self.get_object()
        user_id = request.data.get('user_id', request.user.firebase_uid)
        force_reassign = request.data.get('force_reassign', False)

        logger.info(f"[auto_assign_user] Starting assignment - User: {user_id}, Grouping: {grouping.id}, Force Reassign: {force_reassign}")

        try:
            from django_app.models import User
            user = User.objects.get(firebase_uid=user_id)
            logger.info(f"[auto_assign_user] User found: {user.firebase_uid}")
        except User.DoesNotExist:
            logger.error(f"[auto_assign_user] User not found: {user_id}")
            return Response(
                {'error': 'User not found'},
                status=status.HTTP_404_NOT_FOUND
            )

        existing_membership = Membership.objects.filter(
            user=user,
            group__in=grouping.groups.all()
        ).first()
        
        if existing_membership and not force_reassign:
            logger.warning(f"[auto_assign_user] User already in group {existing_membership.group.id} ({existing_membership.group.name}) and force_reassign=False")
            return Response(
                {
                    'success': False,
                    'error': f'User already in group: {existing_membership.group.name}',
                    'existing_group_id': existing_membership.group.id,
                    'existing_group_name': existing_membership.group.name
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        exclude_group_id = None
        if force_reassign and existing_membership:
            exclude_group_id = existing_membership.group.id
            logger.info(f"[auto_assign_user] Found existing membership in group {exclude_group_id} ({existing_membership.group.name}), will exclude from search")

        logger.info(f"[auto_assign_user] Calling find_best_group_for_user with exclude_group_id={exclude_group_id}")
        find_result = find_best_group_for_user(
            user_id=user_id,
            grouping_id=grouping.id,
            exclude_group_id=exclude_group_id
        )

        logger.info(f"[auto_assign_user] find_best_group_for_user result: {find_result}")

        if not find_result['success']:
            logger.error(f"[auto_assign_user] Failed to find group: {find_result.get('error')}")
            return Response(find_result, status=status.HTTP_400_BAD_REQUEST)

        try:
            group = Group.objects.get(id=find_result['group_id'])
            logger.info(f"[auto_assign_user] Target group found: {group.id} ({group.name})")
        except Group.DoesNotExist:
            logger.error(f"[auto_assign_user] Group not found: {find_result['group_id']}")
            return Response(
                {'error': 'Group not found'},
                status=status.HTTP_404_NOT_FOUND
            )

        logger.info(f"[auto_assign_user] Calling assign_user_to_group - User: {user.firebase_uid}, Group: {group.id}, Remove Existing: {force_reassign}")
        assign_result = assign_user_to_group(
            user=user,
            group=group,
            grouping=grouping,
            remove_existing=force_reassign
        )

        logger.info(f"[auto_assign_user] assign_user_to_group result: {assign_result}")

        if assign_result['success']:
            logger.info(f"[auto_assign_user] Successfully assigned user {user.firebase_uid} to group {group.id} ({group.name})")
            return Response(
                {
                    'success': True,
                    'group_id': group.id,
                    'group_name': group.name,
                    'membership_id': assign_result['membership_id'],
                    'moodle_synced': assign_result['moodle_synced'],
                    'score': find_result.get('score'),
                    'reason': find_result['reason']
                },
                status=status.HTTP_200_OK
            )
        else:
            logger.error(f"[auto_assign_user] Failed to assign user: {assign_result.get('error')}")
            return Response(assign_result, status=status.HTTP_400_BAD_REQUEST)

    @action(
        detail=True,
        methods=["post"],
        url_path="random-assign",
        permission_classes=[permissions.IsAuthenticated]
    )
    def random_assign_user(self, request, pk=None):
        logger = logging.getLogger(__name__)
        grouping = self.get_object()
        user_id = request.data.get('user_id', request.user.firebase_uid)
        force_reassign = request.data.get('force_reassign', False)

        try:
            from django_app.models import User
            user = User.objects.get(firebase_uid=user_id)
        except User.DoesNotExist:
            return Response({'error': 'User not found'}, status=status.HTTP_404_NOT_FOUND)

        existing = Membership.objects.filter(user=user, group__in=grouping.groups.all()).first()
        if existing and not force_reassign:
            return Response({
                'success': False,
                'error': f'User already in group: {existing.group.name}',
                'existing_group_id': existing.group.id
            }, status=status.HTTP_400_BAD_REQUEST)

        exclude_id = existing.group.id if (force_reassign and existing) else None
        find_result = find_random_group_for_user(
            user_id=user_id,
            grouping_id=grouping.id,
            exclude_group_id=exclude_id
        )

        if not find_result['success']:
            return Response(find_result, status=status.HTTP_400_BAD_REQUEST)

        group = Group.objects.get(id=find_result['group_id'])
        assign_result = assign_user_to_group(
            user=user,
            group=group,
            grouping=grouping,
            remove_existing=force_reassign
        )

        if assign_result['success']:
            return Response({
                'success': True,
                'group_id': group.id,
                'group_name': group.name,
                'membership_id': assign_result['membership_id'],
                'moodle_synced': assign_result['moodle_synced'],
                'reason': find_result['reason']
            }, status=status.HTTP_200_OK)
        
        return Response(assign_result, status=status.HTTP_400_BAD_REQUEST)
    
    @action(
        detail=True,
        methods=["post"],
        url_path="push-to-moodle",
        permission_classes=[permissions.IsAuthenticated, IsTeacher]
    )
    def push_to_moodle(self, request, pk=None):
        grouping = self.get_object()
        assignment_id = request.data.get('assignment_id', grouping.assignment_id)
        grouping_name = request.data.get('grouping_name')
        course_id = request.data.get('course_id')

        if not assignment_id:
            return Response(
                {'error': 'assignment_id is required'},
                status=status.HTTP_400_BAD_REQUEST
            )

        if course_id and not grouping.course_id:
            grouping.course_id = int(course_id)
            grouping.save(update_fields=['course_id'])

        result = push_grouping_to_moodle(
            grouping_id=grouping.id,
            assignment_id=assignment_id,
            grouping_name=grouping_name
        )

        if result['success']:
            return Response(result, status=status.HTTP_200_OK)
        else:
            return Response(result, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

    @action(
        detail=True,
        methods=["post"],
        url_path="sync-from-moodle",
        permission_classes=[permissions.IsAuthenticated, IsTeacher]
    )
    def sync_from_moodle(self, request, pk=None):
        grouping = self.get_object()
        result = sync_moodle_members_to_groups(grouping_id=grouping.id)

        if result['success']:
            return Response(result, status=status.HTTP_200_OK)
        else:
            return Response(result, status=status.HTTP_400_BAD_REQUEST)

    @action(
        detail=True,
        methods=["post"],
        url_path="force-group-all",
        permission_classes=[permissions.IsAuthenticated, IsTeacher]
    )
    def force_group_all(self, request, pk=None):
        grouping = self.get_object()
        course_id = request.data.get('course_id', grouping.course_id)

        if not course_id:
            return Response(
                {'error': 'course_id is required'},
                status=status.HTTP_400_BAD_REQUEST
            )

        result = force_group_all_users(
            grouping_id=grouping.id,
            course_id=course_id,
        )

        if result['success']:
            return Response(result, status=status.HTTP_200_OK)
        else:
            return Response(result, status=status.HTTP_400_BAD_REQUEST)

    @action(
        detail=False,
        methods=["post"],
        url_path="check-auto-group",
        permission_classes=[permissions.IsAuthenticated]
    )
    def check_and_auto_group(self, request):
        result = auto_group_past_deadline_groupings()

        if result['success']:
            return Response(result, status=status.HTTP_200_OK)
        else:
            return Response(result, status=status.HTTP_500_INTERNAL_SERVER_ERROR)