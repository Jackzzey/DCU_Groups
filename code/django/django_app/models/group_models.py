from django.db import models
from django.core.exceptions import ValidationError
from django.conf import settings
from django.core.validators import MinValueValidator, MaxValueValidator
from .user_models import User
from django.core.validators import MinValueValidator
from .category_models import Category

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
    type = models.CharField(max_length=20, choices=TYPE_CHOICES, default=TYPE_REGULAR)
    categories = models.ManyToManyField(Category, related_name="groups", blank=True)
    moodle_id = models.IntegerField(null=True, blank=True)
    moodle_grouping_id = models.IntegerField(null=True, blank=True)
    moodle_member_count = models.IntegerField(
        default=0,
        help_text="Count of Moodle-only members not tracked in Django (occupies capacity)"
    )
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
            models.Index(fields=["type"]),
        ]

    def __str__(self):
        return self.name

    def get_available_capacity(self) -> int:
        current_count = self.memberships.count() + self.moodle_member_count
        return max(0, self.member_limit - current_count)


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
        return f"RoleProfile {self.pk}"

class Grouping(models.Model):
    assignment_id = models.IntegerField(
        null=True, blank=True, db_index=True
    )
    moodle_id = models.IntegerField(
        null=True, blank=True
    )
    groups = models.ManyToManyField(
        "Group",
        related_name="groupings",
        blank=True,
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    is_initialized = models.BooleanField(default=False)
    course_id = models.IntegerField(null=True, blank=True)
    initialized_at = models.DateTimeField(null=True, blank=True)
    last_synced_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        indexes = [
            models.Index(fields=["assignment_id"]),
        ]

    def __str__(self):
        return f"Grouping for Assignment {self.assignment_id}"

class GroupingSettings(models.Model):
    class LateJoinerChoices(models.TextChoices):
        FILL_GAPS = "fill_gaps", "Fill Gaps"
        OVERFLOW = "overflow", "Overflow"

    grouping = models.OneToOneField(
        Grouping, on_delete=models.CASCADE, related_name="settings"
    )
    
    max_group_size = models.PositiveIntegerField(
        default=5, validators=[MinValueValidator(2)]
    )
    min_group_size = models.PositiveIntegerField(
        default=2, validators=[MinValueValidator(1)]
    )
    
    enrollment_deadline = models.DateTimeField(
        null=True,
        blank=True,
        help_text="Groups will be locked/finalized after this date",
    )
    auto_group_after_enrollment = models.BooleanField(
        default=True,
        help_text="Trigger the algorithm automatically when deadline passes",
    )
    
    late_joiner_policy = models.CharField(
        max_length=20,
        choices=LateJoinerChoices.choices,
        default=LateJoinerChoices.FILL_GAPS,
    )
    
    professional_networking = models.BooleanField(
        default=False, verbose_name="Social Mixing"
    )
    heterogeneous_grouping = models.BooleanField(
        default=False, verbose_name="Diversify Groups"
    )
    allow_recollaboration = models.BooleanField(default=True)
    
    manual_constraints = models.JSONField(
        default=dict, blank=True, help_text="Store forced pairings or separations"
    )
    
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        verbose_name = "Grouping Settings"
        verbose_name_plural = "Grouping Settings"

    def __str__(self):
        return f"Settings for {self.grouping}"

    def clean(self):
        from django.core.exceptions import ValidationError
        
        if self.min_group_size > self.max_group_size:
            raise ValidationError(
                "Minimum group size cannot be greater than maximum group size"
            )
