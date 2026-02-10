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
    WeekdayModel,
)


class CourseSerializer(serializers.ModelSerializer):
    class Meta:
        model = Course
        fields = ["code", "name", "semester"]

    def create(self, validated_data):
        course, _ = Course.objects.get_or_create(**validated_data)
        return course


class AcademicProfileSerializer(serializers.ModelSerializer):
    courses = CourseSerializer(many=True)

    class Meta:
        model = AcademicProfile
        fields = ["moodle_id", "degree", "year", "courses"]

    def create(self, validated_data):
        courses_data = validated_data.pop("courses", [])
        academic = AcademicProfile.objects.create(**validated_data)
        for course_data in courses_data:
            course = CourseSerializer().create(course_data)
            academic.courses.add(course)
        return academic

    def update(self, instance, validated_data):
        courses_data = validated_data.pop("courses", None)
        if courses_data is not None:
            instance.courses.clear()
            for course_data in courses_data:
                course = CourseSerializer().create(course_data)
                instance.courses.add(course)
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()
        return instance


class TimeRangeSerializer(serializers.ModelSerializer):
    class Meta:
        model = TimeRange
        fields = ["start_time", "end_time"]
        validators = []

    def to_internal_value(self, data):
        def to_time_field(val):
            if isinstance(val, int):
                return time(hour=val)
            if isinstance(val, str) and val.isdigit():
                return time(hour=int(val))
            return val

        if "start_time" in data:
            data["start_time"] = to_time_field(data.get("start_time"))
        if "end_time" in data:
            data["end_time"] = to_time_field(data.get("end_time"))
        return super().to_internal_value(data)

    def create(self, validated_data):
        time_range, _ = TimeRange.objects.get_or_create(**validated_data)
        return time_range


class AvailabilitySerializer(serializers.ModelSerializer):
    time_range = TimeRangeSerializer()

    days = serializers.SlugRelatedField(
        many=True,
        slug_field="name",
        queryset=WeekdayModel.objects.all(),
    )

    class Meta:
        model = Availability
        fields = ["id", "days", "time_range"]

    def create(self, validated_data):
        time_data = validated_data.pop("time_range")
        days_instances = validated_data.pop("days", [])

        start = time(hour=int(time_data["start_time"].hour))
        end = time(hour=int(time_data["end_time"].hour))
        time_range, _ = TimeRange.objects.get_or_create(start_time=start, end_time=end)

        availability = Availability.objects.create(
            time_range=time_range, **validated_data
        )
        availability.days.set(days_instances)
        return availability

    def update(self, instance, validated_data):
        time_data = validated_data.pop("time_range", None)
        days_instances = validated_data.pop("days", None)

        if time_data:
            start = time(hour=int(time_data["start_time"].hour))
            end = time(hour=int(time_data["end_time"].hour))
            time_range, _ = TimeRange.objects.get_or_create(
                start_time=start, end_time=end
            )
            instance.time_range = time_range

        if days_instances is not None:
            instance.days.set(days_instances)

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
        profile = StudyProfile.objects.create(
            availability=availability, **validated_data
        )
        return profile

    def update(self, instance, validated_data):
        availability_data = validated_data.pop("availability", None)
        if availability_data:
            if instance.availability:
                AvailabilitySerializer(instance.availability).update(
                    instance.availability, availability_data
                )
            else:
                instance.availability = AvailabilitySerializer().create(
                    availability_data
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

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        if self.instance is not None:
            self.fields["firebase_uid"].read_only = True
        else:
            self.fields["firebase_uid"].required = True

    def create(self, validated_data):
        academic_data = validated_data.pop("academic_profile")
        study_profile_data = validated_data.pop("study_profile")
        group_role_profile_data = validated_data.pop("group_role_profile")
        firebase_uid = validated_data.pop("firebase_uid")

        academic_profile = AcademicProfileSerializer().create(academic_data)
        group_role_profile = GroupRoleProfile.objects.create(**group_role_profile_data)
        study_profile = StudyProfileSerializer().create(study_profile_data)

        validated_data["username"] = f"user_{uuid.uuid4().hex[:8]}"
        validated_data["firebase_uid"] = firebase_uid

        user = User.objects.create(
            academic_profile=academic_profile,
            study_profile=study_profile,
            group_role_profile=group_role_profile,
            **validated_data,
        )
        return user

    def update(self, instance, validated_data):
        for attr in ["display_name", "age", "pronouns", "bio"]:
            if attr in validated_data:
                setattr(instance, attr, validated_data.get(attr))

        if "academic_profile" in validated_data:
            academic_data = validated_data.pop("academic_profile")
            if instance.academic_profile:
                AcademicProfileSerializer().update(
                    instance.academic_profile, academic_data
                )
            else:
                instance.academic_profile = AcademicProfileSerializer().create(
                    academic_data
                )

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
