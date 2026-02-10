from django.urls import path
from .views import *

urlpatterns = [
    path("courses/", courses_view, name="internal-courses"),
    path(
      "user/<int:user_id>/",
      user_view,
      name="internal-user",
         ),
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
    path(
      "groups/<int:group_id>/",
      group_members_view,
      name="internal-group-members",
    ),

    path("assignments/<int:course_id>/", assignments_view, name="assignments-view"),
    
    path(
      "courses/<int:course_id>/assignments/<int:assignment_id/groups/",
        assignment_groups_view, 
        name="internal-groups"
         ),

    path("courses/<int:course_id>/groups/", groups_view, name="internal-groups"),
    path("courses/<int:course_id>/groupings/", courses_groupings_view, name="internal-course-groupings"),
    path("grouping/<int:grouping_id>/", grouping_view, name="internal-grouping"),
    #groups
    path("groups/create/", create_group_view, name="create-group"),
    path("groups/<int:group_id>/add_members/", add_members_view, name="add-members"),
    path("groups/<int:group_id>/remove_members/", remove_members_view, name="remove-members"),
    path("groups/<int:group_id>/delete/", delete_group_view, name="delete-group"),

    #groupings
    path("groupings/create/", create_grouping_view, name="create-grouping"),
    path("groupings/<int:grouping_id>/assign_group/", assign_group_view, name="assign-group"),
    path("groupings/<int:grouping_id>/remove_group/", remove_group_view, name="remove-group"),
    path("groupings/<int:grouping_id>/delete/", delete_grouping_view, name="delete-grouping"),

]
