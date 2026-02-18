import logging
from rest_framework import viewsets, permissions, status
from rest_framework.response import Response
from rest_framework.decorators import action
from django.db.models import Q
from django_app.models import User, FriendRequest
from ..serializers import FriendRequestSerializer
from django_app.auth.firebase import FirebaseAuthentication

logger = logging.getLogger(__name__)


class FriendRequestViewSet(viewsets.ModelViewSet):
    serializer_class = FriendRequestSerializer
    authentication_classes = [FirebaseAuthentication]
    permission_classes = [permissions.IsAuthenticated]
    
    def get_queryset(self):
        user = self.request.user
        return FriendRequest.objects.filter(
            Q(from_user=user) | Q(to_user=user)
        ).select_related('from_user', 'to_user')
    
    @action(detail=False, methods=["post"], url_path="send")
    def send_friend_request(self, request):
        from_user = request.user
        to_user_uid = request.data.get("to_user_firebase_uid")
        
        if not to_user_uid:
            return Response(
                {"detail": "to_user_firebase_uid is required"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        if from_user.firebase_uid == to_user_uid:
            return Response(
                {"detail": "Cannot send friend request to yourself"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        try:
            to_user = User.objects.get(firebase_uid=to_user_uid)
        except User.DoesNotExist:
            return Response(
                {"detail": "User not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        if from_user.friends.filter(firebase_uid=to_user_uid).exists():
            return Response(
                {"detail": "Already friends with this user"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        existing_request = FriendRequest.objects.filter(
            Q(from_user=from_user, to_user=to_user) |
            Q(from_user=to_user, to_user=from_user)
        ).filter(status=FriendRequest.STATUS_PENDING).first()
        
        if existing_request:
            return Response(
                {"detail": "Friend request already exists"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        friend_request = FriendRequest.objects.create(
            from_user=from_user,
            to_user=to_user
        )
        
        serializer = self.get_serializer(friend_request)
        return Response(serializer.data, status=status.HTTP_201_CREATED)
    
    @action(detail=True, methods=["post"], url_path="accept")
    def accept_friend_request(self, request, pk=None):
        user = request.user
        
        try:
            friend_request = FriendRequest.objects.get(pk=pk, to_user=user)
        except FriendRequest.DoesNotExist:
            return Response(
                {"detail": "Friend request not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        if friend_request.status != FriendRequest.STATUS_PENDING:
            return Response(
                {"detail": "Friend request already processed"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        friend_request.status = FriendRequest.STATUS_ACCEPTED
        friend_request.save()
        
        user.friends.add(friend_request.from_user)
        
        logger.info(
            f"User {user.firebase_uid} accepted friend request from {friend_request.from_user.firebase_uid}"
        )
        
        serializer = self.get_serializer(friend_request)
        return Response(serializer.data, status=status.HTTP_200_OK)
    
    @action(detail=True, methods=["post"], url_path="reject")
    def reject_friend_request(self, request, pk=None):
        user = request.user
        
        try:
            friend_request = FriendRequest.objects.get(pk=pk, to_user=user)
        except FriendRequest.DoesNotExist:
            return Response(
                {"detail": "Friend request not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        if friend_request.status != FriendRequest.STATUS_PENDING:
            return Response(
                {"detail": "Friend request already processed"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        friend_request.status = FriendRequest.STATUS_REJECTED
        friend_request.save()
        
        logger.info(
            f"User {user.firebase_uid} rejected friend request from {friend_request.from_user.firebase_uid}"
        )
        
        serializer = self.get_serializer(friend_request)
        return Response(serializer.data, status=status.HTTP_200_OK)
    
    @action(detail=True, methods=["delete"], url_path="cancel")
    def cancel_friend_request(self, request, pk=None):
        user = request.user
        
        try:
            friend_request = FriendRequest.objects.get(pk=pk, from_user=user)
        except FriendRequest.DoesNotExist:
            return Response(
                {"detail": "Friend request not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        if friend_request.status != FriendRequest.STATUS_PENDING:
            return Response(
                {"detail": "Can only cancel pending friend requests"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        friend_request.delete()
        
        logger.info(
            f"User {user.firebase_uid} cancelled friend request to {friend_request.to_user.firebase_uid}"
        )
        
        return Response(status=status.HTTP_204_NO_CONTENT)
    
    @action(detail=False, methods=["get"], url_path="received")
    def received_requests(self, request):
        user = request.user
        requests = FriendRequest.objects.filter(
            to_user=user,
            status=FriendRequest.STATUS_PENDING
        ).select_related('from_user')
        
        serializer = self.get_serializer(requests, many=True)
        return Response(serializer.data, status=status.HTTP_200_OK)
    
    @action(detail=False, methods=["get"], url_path="sent")
    def sent_requests(self, request):
        user = request.user
        requests = FriendRequest.objects.filter(
            from_user=user,
            status=FriendRequest.STATUS_PENDING
        ).select_related('to_user')
        
        serializer = self.get_serializer(requests, many=True)
        return Response(serializer.data, status=status.HTTP_200_OK)