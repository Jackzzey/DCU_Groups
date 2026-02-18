from django.db import models
from django.contrib.auth.models import AbstractUser
from django.conf import settings
from .category_models import Category
from .friend_models import FriendRequest

class User(AbstractUser):
    firebase_uid = models.CharField(max_length=128, unique=True, null=True, blank=True)
    age = models.PositiveIntegerField(null=True, blank=True)
    bio = models.TextField(null=True, blank=True)
    pronouns = models.CharField(max_length=50, null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    display_name = models.CharField(max_length=128, null=True, blank=True)
    
    moodle_id = models.IntegerField(unique=True, null=True, blank=True)
    
    friends = models.ManyToManyField(
        'self',
        symmetrical=True,
        blank=True,
    )
    interests = models.ManyToManyField(
        Category,
        blank=True,
        related_name='interested_users'
    )
    
    study_profile = models.OneToOneField(
        "StudyProfile", on_delete=models.PROTECT, null=True, blank=True
    )
    group_role_profile = models.OneToOneField(
        "GroupRoleProfile", on_delete=models.PROTECT, null=True, blank=True
    )
    
    def __str__(self):
        return self.username or self.email
    
    def get_pending_friend_requests_count(self):
        return self.received_friend_requests.filter(
            status=FriendRequest.STATUS_PENDING
        ).count()
