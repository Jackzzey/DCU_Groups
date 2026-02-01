from django.db import models
from django.core.exceptions import ValidationError
from django.conf import settings
from .user_models import User

class WeekdayModel(models.Model):
    class Day(models.TextChoices):
        MON = "mon", "Monday"
        TUE = "tue", "Tuesday"
        WED = "wed", "Wednesday"
        THU = "thu", "Thursday"
        FRI = "fri", "Friday"
        SAT = "sat", "Saturday"
        SUN = "sun", "Sunday"

    name = models.CharField(
        max_length=3, 
        choices=Day.choices, 
        unique=True
    )

    def __str__(self):
        return self.get_name_display()

class TimeRange(models.Model):
  start_time = models.TimeField()
  end_time = models.TimeField()

  class Meta:
    unique_together = ('start_time', 'end_time')

  def __str__(self):
        return f"{self.start_time.strftime('%H:%M')}-{self.end_time.strftime('%H:%M')}"

class Availability(models.Model):
    days = models.ManyToManyField(WeekdayModel, blank=True)
    
    time_range = models.ForeignKey(
        "TimeRange",
        on_delete=models.PROTECT,
        null=True,
        blank=True
    )

    def __str__(self):
        day_names = ", ".join([d.name for d in self.days.all()])
        return f"{day_names} @ {self.time_range}"

class StudyProfile(models.Model):
    class StudyStyle(models.TextChoices):
        SOLO = "solo", "Solo"
        GROUP = "group", "Group"
        MIXED = "mixed", "Mixed"

    style = models.CharField(max_length=10, choices=StudyStyle.choices)
    focus = models.FloatField() 
    collaboration = models.FloatField()  
    urgency = models.FloatField()  
    availability = models.OneToOneField(Availability, on_delete=models.PROTECT, null=True)

    def __str__(self):
        return f"{self.style} (Focus: {self.focus}, Collab: {self.collaboration})"

