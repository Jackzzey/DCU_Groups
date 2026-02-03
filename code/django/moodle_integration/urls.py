from django.urls import path
from .views.views import courses_view, assignments_view, groups_view

urlpatterns = [
    path("courses/", courses_view, name="internal-courses"),
    path("courses/<int:course_id>/assignments/", assignments_view, name="internal-assignments"),
    path("courses/<int:course_id>/groups/", groups_view, name="internal-groups"),
]
