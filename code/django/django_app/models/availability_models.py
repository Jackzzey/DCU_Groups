from django.db import models
from django.core.exceptions import ValidationError
from django.conf import settings


User = settings.AUTH_USER_MODEL

class Weekday(models.TextChoices):
    MON = "mon", "Monday"
    TUE = "tue", "Tuesday"
    WED = "wed", "Wednesday"
    THU = "thu", "Thursday"
    FRI = "fri", "Friday"
    SAT = "sat", "Saturday"
    SUN = "sun", "Sunday"

class TimeRange(models.Model):
  start_time = models.TimeField()
  end_time = models.TimeField()

  class Meta:
    unique_together = ('start_time', 'end_time')

  def __str__(self):
    return f"{self.start_time}–{self.end_time}"

class Availability(models.Model):
    user = models.ForeignKey(
       User,
       on_delete=models.CASCADE,
       related_name='availabilities'
    )
    weekday = models.CharField(max_length=3, choices=Weekday.choices)
    time_range = models.OneToOneField(
        "TimeRange",
        on_delete=models.CASCADE,
        null=True,
        blank=True
    )

    class Meta:
      unique_together = ('user', 'weekday', 'time_range')
      indexes = [
          models.Index(fields=['user', 'weekday']),
      ]

    def __str__(self):
        return f"{self.days} {self.time_range}"
