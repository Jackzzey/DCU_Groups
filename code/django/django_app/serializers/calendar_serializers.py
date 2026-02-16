from rest_framework import serializers
from django_app.models import GroupCalendarEvent


class GroupCalendarEventSerializer(serializers.ModelSerializer):
    created_by_name = serializers.CharField(
        source="created_by.display_name", read_only=True
    )
    created_by_id = serializers.CharField(
        source="created_by.firebase_uid", read_only=True
    )

    class Meta:
        model = GroupCalendarEvent
        fields = [
            "id",
            "group",
            "title",
            "description",
            "start_time",
            "end_time",
            "created_by",
            "created_by_name",
            "created_by_id",
            "created_at",
            "updated_at",
        ]
        read_only_fields = ["id", "created_at", "updated_at"]

    def validate(self, data):
        if data["end_time"] <= data["start_time"]:
            raise serializers.ValidationError(
                "End time must be after start time."
            )
        return data
