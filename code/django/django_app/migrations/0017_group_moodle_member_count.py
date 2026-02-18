from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('django_app', '0016_grouping_tracking_fields'),
    ]

    operations = [
        migrations.AddField(
            model_name='group',
            name='moodle_member_count',
            field=models.IntegerField(
                default=0,
                help_text='Count of Moodle-only members not tracked in Django (occupies capacity)'
            ),
        ),
    ]
