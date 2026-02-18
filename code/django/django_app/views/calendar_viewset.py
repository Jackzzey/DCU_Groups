from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.exceptions import PermissionDenied
from django_app.models import GroupCalendarEvent, Membership
from django_app.serializers import GroupCalendarEventSerializer
from datetime import datetime


class CalendarEventViewSet(viewsets.ModelViewSet):
    serializer_class = GroupCalendarEventSerializer
    queryset = GroupCalendarEvent.objects.all()

    def get_queryset(self):
        queryset = GroupCalendarEvent.objects.all()
        group_id = self.request.query_params.get("group_id", None)
        if group_id is not None:
            queryset = queryset.filter(group_id=group_id)

        start_date = self.request.query_params.get("start_date", None)
        end_date = self.request.query_params.get("end_date", None)
        if start_date:
            queryset = queryset.filter(start_time__gte=start_date)
        if end_date:
            queryset = queryset.filter(end_time__lte=end_date)

        return queryset

    def perform_create(self, serializer):
        group = serializer.validated_data["group"]
        if not Membership.objects.filter(
            user=self.request.user, group=group
        ).exists():
            raise PermissionDenied("You must be a member of this group to create events.")

        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        event = self.get_object()
        if event.created_by != self.request.user:
            membership = Membership.objects.filter(
                user=self.request.user, group=event.group
            ).first()
            if not membership or membership.role not in ["Leader", "Administrator"]:
                raise PermissionDenied("Only event creator or group leaders can update events.")

        serializer.save()

    def perform_destroy(self, instance):
        if instance.created_by != self.request.user:
            membership = Membership.objects.filter(
                user=self.request.user, group=instance.group
            ).first()
            if not membership or membership.role not in ["Leader", "Administrator"]:
                raise PermissionDenied("Only event creator or group leaders can delete events.")

        instance.delete()
