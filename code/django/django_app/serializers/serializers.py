from datetime import time
from rest_framework import serializers
from django_app.models import (
    StudyProfile,
    Availability,
    TimeRange,
    WeekdayModel,
)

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
