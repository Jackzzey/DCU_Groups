from rest_framework import serializers
from django_app.models import (
    Group,
    Membership,
    GroupChat,
    Message,
    Category,
    Grouping,
    GroupingSettings,
    GroupRoleProfile
)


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
    sender = serializers.CharField(source="sender.firebase_uid", read_only=True)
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


class GroupChatSerializer(serializers.ModelSerializer):
    messages = serializers.SerializerMethodField()
    group_name = serializers.CharField(source="group.name", read_only=True)

    class Meta:
        model = GroupChat
        fields = ["id", "group", "group_name", "created_at", "messages"]

    def get_messages(self, obj):
        messages = obj.messages.select_related("sender").order_by("-created_at")[:20]
        return MessageSerializer(messages, many=True).data


class GroupingSettingsSerializer(serializers.ModelSerializer):
    class Meta:
        model = GroupingSettings
        fields = [
            "id",
            "max_group_size",
            "min_group_size",
            "enrollment_deadline",
            "auto_group_after_enrollment",
            "late_joiner_policy",
            "professional_networking",
            "heterogeneous_grouping",
            "allow_recollaboration",
            "manual_constraints",
            "created_at",
            "updated_at",
        ]
        read_only_fields = ["id", "created_at", "updated_at"]

    def validate(self, data):
        min_size = data.get("min_group_size")
        max_size = data.get("max_group_size")

        if self.instance:
            min_size = min_size or self.instance.min_group_size
            max_size = max_size or self.instance.max_group_size

        if min_size and max_size and min_size > max_size:
            raise serializers.ValidationError(
                "Minimum group size cannot be greater than maximum group size"
            )

        return data


class GroupingSerializer(serializers.ModelSerializer):
    settings = GroupingSettingsSerializer(read_only=True)
    group_count = serializers.SerializerMethodField()

    class Meta:
        model = Grouping
        fields = [
            "id",
            "assignment_id",
            "moodle_id",
            "group_count",
            "settings",
            "created_at",
            "updated_at",
        ]
        read_only_fields = ["id", "created_at", "updated_at"]

    def get_group_count(self, obj):
        return obj.groups.count()

class GroupingCreateUpdateSerializer(serializers.Serializer):
    assignment_id = serializers.IntegerField()
    grouping_id = serializers.IntegerField(required=False, allow_null=True)
    settings = serializers.DictField()

    def validate_settings(self, value):
        required_fields = ["max_group_size", "min_group_size"]

        for field in required_fields:
            if field not in value:
                raise serializers.ValidationError(
                    f"Settings must include '{field}'"
                )

        min_size = value.get("min_group_size")
        max_size = value.get("max_group_size")

        if min_size and max_size and min_size > max_size:
            raise serializers.ValidationError(
                "Minimum group size cannot be greater than maximum group size"
            )

        return value

class GroupRoleProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = GroupRoleProfile
        fields = ["leadership", "collaboration", "creativity", "reliability"]