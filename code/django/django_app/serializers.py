import uuid
from datetime import time
from rest_framework import serializers
from django_app.models import (
    User,
    AcademicProfile,
    StudyProfile,
    GroupRoleProfile,
    Course,
    Availability,
    TimeRange,
)
import logging

logger = logging.getLogger(__name__)

class CourseSerializer(serializers.ModelSerializer):
    class Meta:
        model = Course
        fields = ["code", "name", "semester"]

class AcademicProfileSerializer(serializers.ModelSerializer):
    courses = CourseSerializer(many=True)

    class Meta:
        model = AcademicProfile
        fields = ["degree", "year", "courses"]

    def create(self, validated_data):
        courses_data = validated_data.pop("courses", [])
        academic = AcademicProfile.objects.create(**validated_data)
        for course_data in courses_data:
            course, _ = Course.objects.get_or_create(**course_data)
            academic.courses.add(course)
        return academic

    def update(self, instance, validated_data):
        courses_data = validated_data.pop("courses", None)
        if courses_data is not None:
            instance.courses.clear()
            for course_data in courses_data:
                course, _ = Course.objects.get_or_create(**course_data)
                instance.courses.add(course)
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()
        return instance

class TimeRangeSerializer(serializers.ModelSerializer):
    start_time = serializers.TimeField()
    end_time = serializers.TimeField()

    class Meta:
        model = TimeRange
        fields = ["start_time", "end_time"]
        validators = [] 

    def to_internal_value(self, data):
        if isinstance(data.get("start_time"), int):
            data["start_time"] = time(hour=data["start_time"])
        if isinstance(data.get("end_time"), int):
            data["end_time"] = time(hour=data["end_time"])
        return super().to_internal_value(data)

class AvailabilitySerializer(serializers.ModelSerializer):
    time_range = TimeRangeSerializer()

    class Meta:
        model = Availability
        fields = ["id", "weekday", "time_range"]

    def create(self, validated_data):
        time_data = validated_data.pop("time_range")
        time_range, _ = TimeRange.objects.get_or_create(**time_data)
        return Availability.objects.create(time_range=time_range, **validated_data)

    def update(self, instance, validated_data):
        time_data = validated_data.pop("time_range", None)
        if time_data:
            time_range, _ = TimeRange.objects.get_or_create(**time_data)
            instance.time_range = time_range
            
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()
        return instance

class StudyProfileSerializer(serializers.ModelSerializer):
    availability = AvailabilitySerializer()

    class Meta:
        model = StudyProfile
        fields = ["style", "focus", "collaboration", "urgency", "availability"]

    def create(self, validated_data):
        availability_data = validated_data.pop("availability")
        time_data = availability_data.pop("time_range")
        
        time_range, _ = TimeRange.objects.get_or_create(**time_data)
        
        user = self.context.get("user")
        if not user:
            raise serializers.ValidationError("User context required.")

        availability = Availability.objects.create(
            user=user,
            time_range=time_range,
            **availability_data
        )

        return StudyProfile.objects.create(availability=availability, **validated_data)

    def update(self, instance, validated_data):
        availability_data = validated_data.pop("availability", None)

        if availability_data:
            time_data = availability_data.pop("time_range", None)
            
            if instance.availability:
                avail_serializer = AvailabilitySerializer(instance.availability, context=self.context)
                avail_serializer.update(instance.availability, {
                    **availability_data,
                    "time_range": time_data
                })
            else:
                user = self.context.get("user")
                time_range, _ = TimeRange.objects.get_or_create(**time_data)
                instance.availability = Availability.objects.create(
                    user=user,
                    time_range=time_range,
                    **availability_data
                )

        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()
        return instance

class GroupRoleProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = GroupRoleProfile
        fields = ["leadership", "collaboration", "creativity", "reliability"]

class UserSerializer(serializers.ModelSerializer):
    id = serializers.CharField(source="pk", read_only=True)
    academic_profile = AcademicProfileSerializer()
    study_profile = StudyProfileSerializer()
    group_role_profile = GroupRoleProfileSerializer()
    display_name = serializers.CharField(required=True)
    firebase_uid = serializers.CharField(required=False, allow_null=True, allow_blank=True)

    class Meta:
        model = User
        fields = [
            "id", "display_name", "firebase_uid", "age", "pronouns", "bio",
            "academic_profile", "study_profile", "group_role_profile",
        ]

    def create(self, validated_data):
        academic_data = validated_data.pop("academic_profile")
        study_profile_data = validated_data.pop("study_profile")
        group_role_profile_data = validated_data.pop("group_role_profile")

        academic_profile = AcademicProfileSerializer().create(academic_data)
        study_profile = StudyProfileSerializer(context=self.context).create(study_profile_data)
        group_role_profile = GroupRoleProfile.objects.create(**group_role_profile_data)

        validated_data["username"] = f"user_{uuid.uuid4().hex[:8]}"
        user = User.objects.create(
            academic_profile=academic_profile,
            study_profile=study_profile,
            group_role_profile=group_role_profile,
            **validated_data,
        )
        return user

    def update(self, instance, validated_data):
        for attr in ["display_name", "firebase_uid", "age", "pronouns", "bio"]:
            if attr in validated_data:
                setattr(instance, attr, validated_data.pop(attr))

        if "academic_profile" in validated_data:
            academic_data = validated_data.pop("academic_profile")
            if instance.academic_profile:
                academic_serializer = AcademicProfileSerializer(instance.academic_profile)
                academic_serializer.update(instance.academic_profile, academic_data)
            else:
                instance.academic_profile = AcademicProfileSerializer().create(academic_data)

        if "study_profile" in validated_data:
            study_data = validated_data.pop("study_profile")
            if instance.study_profile:
                study_serializer = StudyProfileSerializer(instance.study_profile, context={'user': instance})
                study_serializer.update(instance.study_profile, study_data)
            else:
                instance.study_profile = StudyProfileSerializer(context={'user': instance}).create(study_data)

        if "group_role_profile" in validated_data:
            group_data = validated_data.pop("group_role_profile")
            if instance.group_role_profile:
                for attr, value in group_data.items():
                    setattr(instance.group_role_profile, attr, value)
                instance.group_role_profile.save()
            else:
                instance.group_role_profile = GroupRoleProfile.objects.create(**group_data)

        instance.save()
        return instance