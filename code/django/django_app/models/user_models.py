from django.db import models
from django.contrib.auth.models import AbstractUser
from django.conf import settings
from .availability_models import Availability

User = settings.AUTH_USER_MODEL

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

class StudyProfile(models.Model):
    class StudyStyle(models.TextChoices):
        SOLO = "solo", "Solo"
        GROUP = "group", "Group"
        MIXED = "mixed", "Mixed"

    style = models.CharField(max_length=10, choices=StudyStyle.choices)
    focus = models.FloatField() 
    collaboration = models.FloatField()  
    urgency = models.FloatField()  
    availability = models.OneToOneField(Availability, on_delete=models.CASCADE, null=True)

    def __str__(self):
        return f"{self.style} (Focus: {self.focus}, Collab: {self.collaboration})"

