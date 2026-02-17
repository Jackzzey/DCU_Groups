from rest_framework import viewsets, status, permissions
from rest_framework.decorators import action
from rest_framework.response import Response
from django_app.models import GroupJoinRequest, GroupInvitation, Group, Membership, User
from django_app.serializers import GroupJoinRequestSerializer, GroupInvitationSerializer
from django.db.models import Q
from rest_framework.exceptions import ValidationError, PermissionDenied
from django.db import transaction

class GroupJoinRequestViewSet(viewsets.ModelViewSet):
    serializer_class = GroupJoinRequestSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        queryset = GroupJoinRequest.objects.filter(
            Q(user=user) | 
            Q(group__memberships__user=user, group__memberships__role=Membership.ROLE_LEADER)
        ).distinct().select_related('user', 'group')
        group_id = self.request.query_params.get('group_id')
        if group_id:
            queryset = queryset.filter(
                group_id=group_id, 
                status=GroupJoinRequest.STATUS_PENDING
            )
        
        return queryset.distinct().select_related('user', 'group')

    def perform_create(self, serializer):
        user = self.request.user
        group = serializer.validated_data['group']

        if Membership.objects.filter(user=user, group=group).exists():
            raise ValidationError("You are already a member of this group")

        if group.memberships.count() >= group.member_limit:
            raise ValidationError("Group is full")
        
        existing_request = GroupJoinRequest.objects.filter(user=user, group=group).first()
        
        if existing_request:
            if existing_request.status == GroupJoinRequest.STATUS_PENDING:
                raise ValidationError("You already have a pending request for this group")
            else:
                existing_request.delete()

        serializer.save(user=user)


    @action(detail=True, methods=['post'], url_path='approve')
    def approve_request(self, request, pk=None):
        join_request = self.get_object()

        if join_request.status != GroupJoinRequest.STATUS_PENDING:
            return Response({'error': 'Request already processed'}, status=status.HTTP_400_BAD_REQUEST)

        if not Membership.objects.filter(
            user=request.user, 
            group=join_request.group, 
            role=Membership.ROLE_LEADER
        ).exists():
            return Response({'error': 'Unauthorized'}, status=status.HTTP_403_FORBIDDEN)
        try:
            with transaction.atomic():
                join_request.status = GroupJoinRequest.STATUS_APPROVED
                join_request.save()
                Membership.objects.create(
                    user=join_request.user,
                    group=join_request.group,
                    role=Membership.ROLE_MEMBER
                )
                
            return Response({'status': 'Approved'}, status=status.HTTP_200_OK)
            
        except Exception as e:
            return Response({'error': str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=['post'], url_path='reject')
    def reject_request(self, request, pk=None):
        join_request = self.get_object()

        if not Membership.objects.filter(
            user=request.user,
            group=join_request.group,
            role=Membership.ROLE_LEADER
        ).exists():
            return Response(
                {'error': 'Only group leaders can reject requests'},
                status=status.HTTP_403_FORBIDDEN
            )

        join_request.status = GroupJoinRequest.STATUS_REJECTED
        join_request.save()

        return Response(
            {'status': 'Request rejected', 'request_id': join_request.id},
            status=status.HTTP_200_OK
        )


class GroupInvitationViewSet(viewsets.ModelViewSet):
    serializer_class = GroupInvitationSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        queryset = GroupInvitation.objects.all()

        invitation_type = self.request.query_params.get('type', 'received')

        if invitation_type == 'sent':
            queryset = queryset.filter(from_user=user)
        else:
            queryset = queryset.filter(to_user=user, status=GroupInvitation.STATUS_PENDING)

        return queryset.select_related('from_user', 'to_user', 'group')

    def perform_create(self, serializer):
        group = serializer.validated_data['group']
        to_user = serializer.validated_data['to_user']

        if not Membership.objects.filter(user=self.request.user, group=group).exists():
            raise PermissionDenied("You must be a member of the group to invite others")

        if Membership.objects.filter(user=to_user, group=group).exists():
            raise PermissionDenied("User is already a member of this group")

        if group.memberships.count() >= group.member_limit:
            raise PermissionDenied("Group is full")

        serializer.save(from_user=self.request.user)

    @action(detail=True, methods=['post'], url_path='accept')
    def accept_invitation(self, request, pk=None):
        invitation = self.get_object()

        if invitation.to_user != request.user:
            return Response(
                {'error': 'You can only accept invitations sent to you'},
                status=status.HTTP_403_FORBIDDEN
            )

        if invitation.group.memberships.count() >= invitation.group.member_limit:
            return Response(
                {'error': 'Group is full'},
                status=status.HTTP_400_BAD_REQUEST
            )

        invitation.status = GroupInvitation.STATUS_ACCEPTED
        invitation.save()

        Membership.objects.create(
            user=invitation.to_user,
            group=invitation.group,
            role=Membership.ROLE_MEMBER
        )

        return Response(
            {'status': 'Invitation accepted', 'invitation_id': invitation.id},
            status=status.HTTP_200_OK
        )

    @action(detail=True, methods=['post'], url_path='reject')
    def reject_invitation(self, request, pk=None):
        invitation = self.get_object()

        if invitation.to_user != request.user:
            return Response(
                {'error': 'You can only reject invitations sent to you'},
                status=status.HTTP_403_FORBIDDEN
            )

        invitation.status = GroupInvitation.STATUS_REJECTED
        invitation.save()

        return Response(
            {'status': 'Invitation rejected', 'invitation_id': invitation.id},
            status=status.HTTP_200_OK
        )
