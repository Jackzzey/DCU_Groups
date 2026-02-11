from django.db import models
from django.contrib.auth.models import AbstractUser
from django.conf import settings


class User(AbstractUser):
    firebase_uid = models.CharField(max_length=128, unique=True, null=True, blank=True)
    age = models.PositiveIntegerField(null=True, blank=True)
    bio = models.TextField(null=True, blank=True)
    pronouns = models.CharField(max_length=50, null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    display_name = models.CharField(max_length=128, null=True, blank=True)

    # Links to other profiles
    academic_profile = models.OneToOneField(
        "AcademicProfile", on_delete=models.PROTECT, blank=True
    )
    study_profile = models.OneToOneField(
        "StudyProfile", on_delete=models.PROTECT, blank=True
    )
    group_role_profile = models.OneToOneField(
        "GroupRoleProfile", on_delete=models.PROTECT, blank=True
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
    moodle_id = models.IntegerField(unique=True,null=True, blank=True)
    degree = models.CharField(max_length=100, blank=True)
    year = models.PositiveSmallIntegerField()
    courses = models.ManyToManyField(Course, blank=True)

    def __str__(self):
        return f"Moodle User: {self.degree} Year {self.year}"
