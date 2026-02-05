from django.db import models
from django.core.exceptions import ValidationError
from django.conf import settings
from django.core.validators import MinValueValidator, MaxValueValidator
from .user_models import Course
from .user_models import User


class Category(models.Model):
    name = models.CharField(max_length=100, unique=True)
    description = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        verbose_name_plural = "Categories"
        ordering = ['name']

    def __str__(self):
        return self.name


class Group(models.Model):
    TYPE_ACADEMIC = "academic"
    TYPE_CLUB_SOCIETY = "club_society"
    TYPE_REGULAR = "regular"
    
    TYPE_CHOICES = [
        (TYPE_ACADEMIC, "Academic"),
        (TYPE_CLUB_SOCIETY, "Club & Society"),
        (TYPE_REGULAR, "Regular"),
    ]
    
    name = models.CharField(max_length=100)
    type = models.CharField(
        max_length=20,
        choices=TYPE_CHOICES,
        default=TYPE_REGULAR
    )
    categories = models.ManyToManyField(
        Category,
        related_name="groups",
        blank=True
    )
    moodle_id = models.IntegerField(null=True, blank=True)
    moodle_grouping_id = models.IntegerField(null=True, blank=True)
    member_limit = models.IntegerField(default=50)
    leader = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="leading_groups",
    )
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        indexes = [
            models.Index(fields=['type']),
        ]

    def __str__(self):
        return self.name


class GroupChat(models.Model):
    group = models.OneToOneField(Group, on_delete=models.CASCADE, related_name="chat")
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Chat for {self.group.name}"


class Message(models.Model):
    chat = models.ForeignKey(
        GroupChat, on_delete=models.CASCADE, related_name="messages"
    )
    sender = models.ForeignKey(User, on_delete=models.CASCADE)
    content = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)

    def clean(self):
        if not Membership.objects.filter(
            user=self.sender, group=self.chat.group
        ).exists():
            raise ValidationError("User is not a member of this group.")

    def __str__(self):
        return f"{self.sender}: {self.content[:30]}"


class Membership(models.Model):
    ROLE_LEADER = "Leader"
    ROLE_MEMBER = "Member"
    ROLE_ADMINISTRATOR = "Administrator"
    ROLE_CHOICES = [
        ("Leader", "Leader"),
        ("Member", "Member"),
        ("Administrator", "Administrator"),
    ]
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="memberships",
        to_field="firebase_uid",
    )
    group = models.ForeignKey(
        Group, on_delete=models.CASCADE, related_name="memberships"
    )
    role = models.CharField(max_length=20, choices=ROLE_CHOICES, default=ROLE_MEMBER)
    joined_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ("user", "group")
        indexes = [
            models.Index(fields=["group", "role"]),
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