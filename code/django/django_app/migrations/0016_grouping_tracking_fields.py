from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('django_app', '0015_groupinvitation_alter_groupjoinrequest_options_and_more'),
    ]

    operations = [
        migrations.AddField(
            model_name='grouping',
            name='is_initialized',
            field=models.BooleanField(default=False),
        ),
        migrations.AddField(
            model_name='grouping',
            name='course_id',
            field=models.IntegerField(blank=True, null=True),
        ),
        migrations.AddField(
            model_name='grouping',
            name='initialized_at',
            field=models.DateTimeField(blank=True, null=True),
        ),
        migrations.AddField(
            model_name='grouping',
            name='last_synced_at',
            field=models.DateTimeField(blank=True, null=True),
        ),
    ]
