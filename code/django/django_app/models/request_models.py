from django.db import models
from django.conf import settings

User = settings.AUTH_USER_MODEL


class GroupJoinRequest(models.Model):
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='join_requests',
        
    )
    group = models.ForeignKey(
        'Group',
        on_delete=models.CASCADE,
        related_name='join_requests'
    )
    approved = models.BooleanField(null=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('user', 'group')

    def __str__(self):
        return f"{self.user} → {self.group}"
