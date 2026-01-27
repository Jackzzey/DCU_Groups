import uuid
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
    class Meta:
        model = TimeRange
        fields = ["start_time", "end_time"]


class AvailabilitySerializer(serializers.ModelSerializer):
    time_range = TimeRangeSerializer()

    class Meta:
        model = Availability
        fields = ["id", "weekday","time_range"]

    def create(self, validated_data):
        time_data = validated_data.pop("time_range")
        time_range = TimeRange.objects.create(**time_data)
        availability = Availability.objects.create(
            time_range=time_range, **validated_data
        )
        return availability

    def update(self, instance, validated_data):
        time_data = validated_data.pop("time_range", None)
        if time_data:
            TimeRangeSerializer().update(instance.time_range, time_data)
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
        availability = AvailabilitySerializer().create(availability_data)
        return StudyProfile.objects.create(availability=availability, **validated_data)

    def update(self, instance, validated_data):
        availability_data = validated_data.pop("availability", None)
        if availability_data:
            AvailabilitySerializer().update(instance.availability, availability_data)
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
    firebase_uid = serializers.CharField(
        required=False, allow_null=True, allow_blank=True
    )

    class Meta:
        model = User
        fields = [
            "id",
            "display_name",
            "firebase_uid",
            "age",
            "pronouns",
            "bio",
            "academic_profile",
            "study_profile",
            "group_role_profile",
        ]

    def create(self, validated_data):
        display_name = validated_data.pop("display_name")
        firebase_uid = validated_data.pop("firebase_uid", None)

        validated_data["username"] = f"user_{uuid.uuid4().hex[:8]}"

        academic_data = validated_data.pop("academic_profile")
        study_profile_data = validated_data.pop("study_profile")
        group_role_profile_data = validated_data.pop("group_role_profile")

        academic_profile = AcademicProfileSerializer().create(academic_data)
        study_profile = StudyProfileSerializer().create(study_profile_data)
        group_role_profile = GroupRoleProfile.objects.create(**group_role_profile_data)

        user = User.objects.create(
            academic_profile=academic_profile,
            study_profile=study_profile,
            group_role_profile=group_role_profile,
            firebase_uid=firebase_uid,
            **validated_data,
        )
        user.display_name = display_name
        user.save()
        return user

    def update(self, instance, validated_data):
        display_name = validated_data.pop("display_name", None)
        if display_name:
            instance.display_name = display_name

        firebase_uid = validated_data.pop("firebase_uid", None)
        if firebase_uid is not None:
            instance.firebase_uid = firebase_uid

        for attr in ["age", "pronouns", "bio"]:
            if attr in validated_data:
                setattr(instance, attr, validated_data[attr])

        academic_data = validated_data.pop("academic_profile", None)
        if academic_data:
            if instance.academic_profile:
                AcademicProfileSerializer().update(
                    instance.academic_profile, academic_data
                )
            else:
                instance.academic_profile = AcademicProfileSerializer().create(
                    academic_data
                )

        study_data = validated_data.pop("study_profile", None)
        if study_data:
            if instance.study_profile:
                StudyProfileSerializer().update(instance.study_profile, study_data)
            else:
                instance.study_profile = StudyProfileSerializer().create(study_data)

        group_data = validated_data.pop("group_role_profile", None)
        if group_data:
            if instance.group_role_profile:
                GroupRoleProfile.objects.filter(
                    id=instance.group_role_profile.id
                ).update(**group_data)
            else:
                instance.group_role_profile = GroupRoleProfile.objects.create(
                    **group_data
                )

        instance.save()
        return instance
