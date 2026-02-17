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
        start_time = data.get("start_time")
        end_time = data.get("end_time")

        if self.instance:
            if start_time is None:
                start_time = self.instance.start_time
            if end_time is None:
                end_time = self.instance.end_time

        if start_time and end_time and end_time <= start_time:
            raise serializers.ValidationError(
                "End time must be after start time."
            )
        return data
