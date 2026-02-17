from django.db import migrations
import os
import json


def load_categories(apps, schema_editor):
    Category = apps.get_model('django_app', 'Category')
    
    migration_dir = os.path.dirname(__file__)
    categories_file = os.path.join(migration_dir, 'categories.json')
    
    if not os.path.exists(categories_file):
        print(f"Warning: {categories_file} not found. Skipping category population.")
        return
    
    with open(categories_file, 'r') as f:
        categories_data = json.load(f)
    
    for category_data in categories_data:
        Category.objects.get_or_create(
            name=category_data['name'],
            defaults={'description': category_data.get('description', '')}
        )
    
    print(f"Successfully loaded {len(categories_data)} categories")


def reverse_categories(apps, schema_editor):
    Category = apps.get_model('django_app', 'Category')
    Category.objects.all().delete()


class Migration(migrations.Migration):
    dependencies = [
        ('django_app', '0005_category_group_type_group_categories_and_more'),
    ]
    
    operations = [
        migrations.RunPython(load_categories, reverse_categories),
    ]