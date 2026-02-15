# django_app/migrations/0002_populate_weekdays.py
from django.db import migrations


def populate_weekdays(apps, schema_editor):
    WeekdayModel = apps.get_model("django_app", "WeekdayModel")
    weekdays = [
        ("mon", "Monday"),
        ("tue", "Tuesday"),
        ("wed", "Wednesday"),
        ("thu", "Thursday"),
        ("fri", "Friday"),
        ("sat", "Saturday"),
        ("sun", "Sunday"),
    ]
    for code, name in weekdays:
        WeekdayModel.objects.get_or_create(name=code)


class Migration(migrations.Migration):

    dependencies = [
        ("django_app", "0001_initial"),
    ]

    operations = [
        migrations.RunPython(populate_weekdays),
    ]
