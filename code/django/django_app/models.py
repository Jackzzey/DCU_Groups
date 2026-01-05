from django.db import models
from django.contrib.auth.models import AbstractUser
from django.core.exceptions import ValidationError


class User(AbstractUser):
    firebase_uid = models.CharField(max_length=128, unique=True, null=True, blank=True)
    age = models.PositiveIntegerField(null=True, blank=True)
    bio = models.TextField(null=True, blank=True)
    pronouns = models.CharField(max_length=50, null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    display_name = models.CharField(max_length=128, null=True, blank=True)

    # Links to other profiles
    academic_profile = models.OneToOneField(
        "AcademicProfile", on_delete=models.SET_NULL, null=True, blank=True
    )
    study_profile = models.OneToOneField(
        "StudyProfile", on_delete=models.SET_NULL, null=True, blank=True
    )
    group_role_profile = models.OneToOneField(
        "GroupRoleProfile", on_delete=models.SET_NULL, null=True, blank=True
    )

    def __str__(self):
        return self.username or self.email


class Course(models.Model):
    code = models.CharField(max_length=20)
    name = models.CharField(max_length=100)
    semester = models.CharField(max_length=20)

    def __str__(self):
        return f"{self.code} - {self.name}"


class AcademicProfile(models.Model):
    degree = models.CharField(max_length=100, blank=True)
    year = models.PositiveSmallIntegerField()
    courses = models.ManyToManyField(Course, blank=True)

    def __str__(self):
        return f"{self.degree} Year {self.year}"


class Weekday(models.TextChoices):
    MON = "mon", "Monday"
    TUE = "tue", "Tuesday"
    WED = "wed", "Wednesday"
    THU = "thu", "Thursday"
    FRI = "fri", "Friday"
    SAT = "sat", "Saturday"
    SUN = "sun", "Sunday"

class TimeRange(models.Model):
    start_hour = models.PositiveSmallIntegerField()  # 0–23
    end_hour = models.PositiveSmallIntegerField()    # 1–24

    def clean(self):
        # Validate hours
        if not (0 <= self.start_hour < 24):
            raise ValidationError("start_hour must be between 0 and 23")
        if not (0 < self.end_hour <= 24):
            raise ValidationError("end_hour must be between 1 and 24")
        if self.start_hour >= self.end_hour:
            raise ValidationError("start_hour must be less than end_hour")

    def __str__(self):
        return f"{self.start_hour}:00 - {self.end_hour}:00"

class Availability(models.Model):
    days = models.JSONField()
    time_range = models.OneToOneField(
        "TimeRange",
        on_delete=models.CASCADE,
        null=True,
        blank=True
    )

    def __str__(self):
        return f"{self.days} {self.time_range}"




class StudyProfile(models.Model):
    class StudyStyle(models.TextChoices):
        SOLO = "solo", "Solo"
        GROUP = "group", "Group"
        MIXED = "mixed", "Mixed"

    style = models.CharField(max_length=10, choices=StudyStyle.choices)
    focus = models.FloatField()  # 0-1
    collaboration = models.FloatField()  # 0-1
    urgency = models.FloatField()  # 0-1
    availability = models.OneToOneField(Availability, on_delete=models.CASCADE, null=True)

    def __str__(self):
        return f"{self.style} (Focus: {self.focus}, Collab: {self.collaboration})"


class GroupRoleProfile(models.Model):
    leadership = models.FloatField()
    collaboration = models.FloatField()
    creativity = models.FloatField()
    reliability = models.FloatField()

    def __str__(self):
        return f"Lead:{self.leadership} Collab:{self.collaboration} Creativity:{self.creativity} Reliability:{self.reliability}"

