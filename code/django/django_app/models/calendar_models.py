from django.db import models
from .group_models import Group
from .user_models import User


class GroupCalendarEvent(models.Model):
    group = models.ForeignKey(
        Group, on_delete=models.CASCADE, related_name="calendar_events"
    )
    title = models.CharField(max_length=200)
    description = models.TextField(blank=True)
    start_time = models.DateTimeField()
    end_time = models.DateTimeField()
    created_by = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, related_name="created_events"
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["start_time"]
        indexes = [
            models.Index(fields=["group", "start_time"]),
        ]

    def __str__(self):
        return f"{self.title} - {self.group.name}"
