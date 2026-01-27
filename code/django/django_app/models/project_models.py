from django.db import models
from django.core.exceptions import ValidationError
from django.conf import settings
from django.core.validators import MinValueValidator, MaxValueValidator
from .user_models import Course
from .user_models import User


class Project(models.Model):
    title = models.CharField(max_length=200)
    description = models.TextField()
    course = models.ForeignKey(Course, on_delete=models.CASCADE)
    deadline = models.DateField()
    max_group_size = models.PositiveIntegerField(default=3)

    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return self.title
  

class Group(models.Model):
    name = models.CharField(max_length=100)
    project = models.ForeignKey(Project, on_delete=models.CASCADE)
    leader = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='leading_groups'
    )
    created_at = models.DateTimeField(auto_now_add=True)
    

    def __str__(self):
        return self.name
    
class Membership(models.Model):
    ROLE_LEADER = 'leader'
    ROLE_MEMBER = 'member'
    
    ROLE_CHOICES = [
        ('leader', 'Leader'),
        ('member', 'Member'),
    ]

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='memberships'
      )
    
    group = models.ForeignKey(
        Group,
        on_delete=models.CASCADE,
        related_name='memberships'
    )

    role = models.CharField(
        max_length=10,
        choices=ROLE_CHOICES,
        default=ROLE_MEMBER
    )

    joined_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('user', 'group')
        indexes = [
            models.Index(fields=['group', 'role']),
        ]

    def __str__(self):
        return f"{self.user} -> {self.group} ({self.role})" 
    

class GroupRoleProfile(models.Model):
    

    leadership = models.FloatField(
        validators=[MinValueValidator(0), MaxValueValidator(10)]
    )
    collaboration = models.FloatField(
        validators=[MinValueValidator(0), MaxValueValidator(10)]
    )
    creativity = models.FloatField(
        validators=[MinValueValidator(0), MaxValueValidator(10)]
    )
    reliability = models.FloatField(
        validators=[MinValueValidator(0), MaxValueValidator(10)]
    )

    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.user} role profile"
