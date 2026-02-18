import uuid
from datetime import time
from rest_framework import serializers
from django_app.models import (
    User,
    Category,
    FriendRequest,
    StudyProfile,
    GroupRoleProfile,
    Availability,
    TimeRange,
    WeekdayModel,
)

class FriendRequestSerializer(serializers.ModelSerializer):
    from_user = serializers.CharField(source='from_user.firebase_uid', read_only=True)
    to_user = serializers.CharField(source='to_user.firebase_uid', read_only=True)
    from_user_display_name = serializers.CharField(source='from_user.display_name', read_only=True)
    to_user_display_name = serializers.CharField(source='to_user.display_name', read_only=True)
    
    class Meta:
        model = FriendRequest
        fields = [
            'id',
            'from_user',
            'to_user',
            'from_user_display_name',
            'to_user_display_name',
            'status',
            'created_at',
            'updated_at'
        ]
        read_only_fields = ['created_at', 'updated_at']
