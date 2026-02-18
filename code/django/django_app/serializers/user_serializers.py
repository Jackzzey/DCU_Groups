import uuid
from datetime import time
from rest_framework import serializers
from django_app.models import (
    User,
    Category,
    GroupRoleProfile,
)

from django_app.serializers import (
  StudyProfileSerializer,
  GroupRoleProfileSerializer,
  CategorySerializer
)
class UserSerializer(serializers.ModelSerializer):
    id = serializers.CharField(source="pk", read_only=True)
    study_profile = StudyProfileSerializer(required=False)
    group_role_profile = GroupRoleProfileSerializer(required=False)
    display_name = serializers.CharField(required=True)
    
    interests = CategorySerializer(many=True, required=False)
    friends = serializers.SerializerMethodField()
    
    moodle_id = serializers.IntegerField(required=False, allow_null=True)

    class Meta:
        model = User
        fields = [
            "id",
            "display_name",
            "firebase_uid",
            "age",
            "pronouns",
            "bio",
            "moodle_id",
            "interests",
            "friends",
            "study_profile",
            "group_role_profile",
        ]

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        if self.instance is not None:
            self.fields["firebase_uid"].read_only = True
        else:
            self.fields["firebase_uid"].required = True
    
    def get_friends(self, obj):
        return [
            {
                "firebase_uid": friend.firebase_uid,
                "display_name": friend.display_name
            }
            for friend in obj.friends.all()
        ]

    def create(self, validated_data):
        interests_data = validated_data.pop("interests", [])
        study_profile_data = validated_data.pop("study_profile", None)
        group_role_profile_data = validated_data.pop("group_role_profile", None)
        firebase_uid = validated_data.pop("firebase_uid")

        group_role_profile = None
        if group_role_profile_data:
            group_role_profile = GroupRoleProfile.objects.create(**group_role_profile_data)
        
        study_profile = None
        if study_profile_data:
            study_profile = StudyProfileSerializer().create(study_profile_data)

        validated_data["username"] = f"user_{uuid.uuid4().hex[:8]}"
        validated_data["firebase_uid"] = firebase_uid

        user = User.objects.create(
            study_profile=study_profile,
            group_role_profile=group_role_profile,
            **validated_data,
        )
        
        if interests_data:
            for interest_data in interests_data:
                category, _ = Category.objects.get_or_create(
                    name=interest_data.get('name'),
                    defaults={'description': interest_data.get('description', '')}
                )
                user.interests.add(category)
        
        return user

    def update(self, instance, validated_data):
        interests_data = validated_data.pop("interests", None)
        
        for attr in ["display_name", "age", "pronouns", "bio", "moodle_id", ]:
            if attr in validated_data:
                setattr(instance, attr, validated_data.get(attr))

        if interests_data is not None:
            instance.interests.clear()
            for interest_data in interests_data:
                category, _ = Category.objects.get_or_create(
                    name=interest_data.get('name'),
                    defaults={'description': interest_data.get('description', '')}
                )
                instance.interests.add(category)

        if "study_profile" in validated_data:
            study_data = validated_data.pop("study_profile")
            if instance.study_profile:
                StudyProfileSerializer().update(instance.study_profile, study_data)
            else:
                instance.study_profile = StudyProfileSerializer().create(study_data)

        if "group_role_profile" in validated_data:
            group_data = validated_data.pop("group_role_profile")
            if instance.group_role_profile:
                for attr, value in group_data.items():
                    setattr(instance.group_role_profile, attr, value)
                instance.group_role_profile.save()
            else:
                instance.group_role_profile = GroupRoleProfile.objects.create(
                    **group_data
                )

        instance.save()
        return instance