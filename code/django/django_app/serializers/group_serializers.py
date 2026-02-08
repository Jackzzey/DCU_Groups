from rest_framework import serializers
from django_app.models import Group, Membership, GroupChat, Message, Category


class CategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = Category
        fields = ["id", "name", "description", "created_at"]
        read_only_fields = ["created_at"]


class GroupSerializer(serializers.ModelSerializer):
    members = serializers.SerializerMethodField()
    leader = serializers.PrimaryKeyRelatedField(read_only=True)
    categories = CategorySerializer(many=True, read_only=True)
    category_ids = serializers.PrimaryKeyRelatedField(
        many=True,
        queryset=Category.objects.all(),
        write_only=True,
        required=False,
        source="categories",
    )
    member_count = serializers.SerializerMethodField()

    class Meta:
        model = Group
        fields = [
            "id",
            "moodle_id",
            "moodle_grouping_id",
            "name",
            "type",
            "categories",
            "category_ids",
            "member_limit",
            "leader",
            "members",
            "member_count",
            "created_at",
        ]
        read_only_fields = ["created_at", "leader", "member_count"]

    def get_members(self, obj):
        memberships = obj.memberships.select_related("user")
        return [
            {
                "user_id": m.user.firebase_uid,
                "display_name": m.user.display_name,
                "role": m.role,
                "joined_at": m.joined_at,
            }
            for m in memberships
        ]

    def get_member_count(self, obj):
        return obj.memberships.count()

    def create(self, validated_data):
        request = self.context["request"]
        user = request.user
        categories = validated_data.pop("categories", [])

        group = Group.objects.create(leader=user, **validated_data)

        if categories:
            group.categories.set(categories)

        Membership.objects.create(
            user=user,
            group=group,
            role=Membership.ROLE_LEADER,
        )
        GroupChat.objects.create(group=group)

        return group

    def update(self, instance, validated_data):
        categories = validated_data.pop("categories", None)

        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()

        if categories is not None:
            instance.categories.set(categories)

        return instance


class GroupListSerializer(serializers.ModelSerializer):
    categories = CategorySerializer(many=True, read_only=True)
    member_count = serializers.SerializerMethodField()
    leader_name = serializers.CharField(source="leader.display_name", read_only=True)

    class Meta:
        model = Group
        fields = [
            "id",
            "name",
            "type",
            "categories",
            "member_limit",
            "member_count",
            "leader_name",
            "created_at",
        ]
        read_only_fields = ["created_at"]

    def get_member_count(self, obj):
        return obj.memberships.count()


class MembershipSerializer(serializers.ModelSerializer):
    user_display_name = serializers.CharField(
        source="user.display_name", read_only=True
    )
    group_name = serializers.CharField(source="group.name", read_only=True)

    class Meta:
        model = Membership
        fields = [
            "id",
            "user",
            "user_display_name",
            "group",
            "group_name",
            "role",
            "joined_at",
        ]
        read_only_fields = ["joined_at"]


class MessageSerializer(serializers.ModelSerializer):
    sender = serializers.PrimaryKeyRelatedField(read_only=True)
    sender_name = serializers.CharField(source="sender.display_name", read_only=True)

    class Meta:
        model = Message
        fields = ["id", "chat", "sender", "sender_name", "content", "created_at"]
        read_only_fields = ["created_at", "sender", "sender_name"]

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
    group_name = serializers.CharField(source="group.name", read_only=True)

    class Meta:
        model = GroupChat
        fields = ["id", "group", "group_name", "created_at", "messages"]

    def get_messages(self, obj):
        messages = obj.messages.select_related("sender").order_by("-created_at")[:20]
        return MessageSerializer(messages, many=True).data
