from django.db import models

class Student(models.Model):
    external_id = models.PositiveIntegerField(unique=True, help_text="Moodle User ID")
    
    fullname = models.CharField(max_length=255)
    email = models.EmailField(unique=True)
    
    moodle_course_id = models.PositiveIntegerField()
    
    date_synced = models.DateTimeField(auto_now=True)
    is_active = models.BooleanField(default=True)

    def __str__(self):
        return f"{self.fullname} ({self.external_id})"

    class Meta:
        ordering = ['fullname']