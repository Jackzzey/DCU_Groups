from rest_framework import serializers
from django_app.models import Group, Membership, GroupChat, Message


class GroupSerializer(serializers.ModelSerializer):
    members = serializers.SerializerMethodField()
    leader = serializers.PrimaryKeyRelatedField(read_only=True)

    class Meta:
        model = Group
        fields = [
            "id",
            "moodle_id",
            "moodle_grouping_id",
            "name",
            "leader",
            "members",
            "created_at",
        ]
        read_only_fields = ["created_at", "leader"]

    def get_members(self, obj):
        memberships = obj.memberships.select_related("user")
        return [
            {
                "user_id": m.user.id,
                "display_name": m.user.display_name,
                "role": m.role,
            }
            for m in memberships
        ]

    def create(self, validated_data):
        request = self.context["request"]
        user = request.user

        group = Group.objects.create(leader=user, **validated_data)

        Membership.objects.create(
            user=user,
            group=group,
            role=Membership.ROLE_LEADER,
        )

        GroupChat.objects.create(group=group)

        return group


class MessageSerializer(serializers.ModelSerializer):
    sender = serializers.PrimaryKeyRelatedField(read_only=True)

    class Meta:
        model = Message
        fields = ["id", "chat", "sender", "content", "created_at"]
        read_only_fields = ["created_at", "sender"]

    def validate(self, data):
        request = self.context["request"]
        user = request.user
        chat = data["chat"]

        if not Membership.objects.filter(user=user, group=chat.group).exists():
            raise serializers.ValidationError("You are not a member of this group.")

        return data

    def create(self, validated_data):
        request = self.context["request"]
        return Message.objects.create(sender=request.user, **validated_data)


class GroupChatSerializer(serializers.ModelSerializer):
    messages = serializers.SerializerMethodField()

    class Meta:
        model = GroupChat
        fields = ["id", "group", "created_at", "messages"]

    def get_messages(self, obj):
        messages = obj.messages.order_by("-created_at")[:20]
        return MessageSerializer(messages, many=True).data
