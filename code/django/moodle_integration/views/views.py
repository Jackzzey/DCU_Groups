from django.http import JsonResponse
from ..services.moodle_assignments import *
from ..services.moodle_groupings import *
from ..services.moodle_groups import *
from ..services.moodle_user_and_courses import *
from .internal_moodle import internal_only

@internal_only
def courses_view(request):
    return JsonResponse(get_courses(), safe=False)

@internal_only
def user_view(request, user_id: int):
    return JsonResponse(get_user_by_id(user_id), safe=False)

@internal_only
def users_courses_view(request, user_id: int):
    return JsonResponse(get_users_courses(user_id), safe=False)

@internal_only
def users_courses_with_assignments_view(request, user_id: int):
    return JsonResponse(get_users_courses_with_assignments(user_id), safe=False)

@internal_only
def assignments_view(request, course_id: int):
    return JsonResponse(get_assignments(course_id), safe=False)

@internal_only
def group_members_view(request, group_id: int):
    return JsonResponse(get_group_members(group_id), safe=False)

@internal_only
def groups_view(request, course_id: int):
    return JsonResponse(get_course_groups(course_id), safe=False)

@internal_only
def courses_groupings_view(request, course_id: int):
    return JsonResponse(get_course_groupings(course_id), safe=False)

@internal_only
def grouping_view(request, grouping_id: int):
    return JsonResponse(get_grouping(grouping_id), safe=False)