from rest_framework import serializers
from django_app.models import GroupJoinRequest, GroupInvitation


class GroupJoinRequestSerializer(serializers.ModelSerializer):
    user_id = serializers.CharField(source='user.firebase_uid', read_only=True)
    user_name = serializers.CharField(source='user.display_name', read_only=True)
    group_name = serializers.CharField(source='group.name', read_only=True)

    class Meta:
        model = GroupJoinRequest
        fields = [
            'id',
            'user',
            'user_id',
            'user_name',
            'group',
            'group_name',
            'status',
            'message',
            'created_at',
            'updated_at',
        ]
        read_only_fields = ['id', 'user', 'created_at', 'updated_at', 'user_id', 'user_name', 'group_name']


class GroupInvitationSerializer(serializers.ModelSerializer):
    from_user_id = serializers.CharField(source='from_user.firebase_uid', read_only=True)
    from_user_name = serializers.CharField(source='from_user.display_name', read_only=True)
    to_user_id = serializers.CharField(source='to_user.firebase_uid', read_only=True)
    to_user_name = serializers.CharField(source='to_user.display_name', read_only=True)
    group_name = serializers.CharField(source='group.name', read_only=True)

    class Meta:
        model = GroupInvitation
        fields = [
            'id',
            'from_user',
            'from_user_id',
            'from_user_name',
            'to_user',
            'to_user_id',
            'to_user_name',
            'group',
            'group_name',
            'status',
            'message',
            'created_at',
            'updated_at',
        ]
        read_only_fields = [
            'id',
            'from_user',
            'created_at',
            'updated_at',
            'from_user_id',
            'from_user_name',
            'to_user_id',
            'to_user_name',
            'group_name',
        ]
