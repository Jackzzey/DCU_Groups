from django.urls import path
from .views.views import *

urlpatterns = [
    path("courses/", courses_view, name="internal-courses"),
    path(
        "users/<int:user_id>/courses/",
        users_courses_view,
        name="internal-users-courses",
    ),
    path(
        "users/<int:user_id>/courses/assignments",
        users_courses_with_assignments_view,
        name="internal-users-courses-with-assignments",
    ),
    path(
        "courses/<int:course_id>/assignments/",
        assignments_view,
        name="internal-assignments",
    ),
    path("courses/<int:course_id>/groups/", groups_view, name="internal-groups"),
]
