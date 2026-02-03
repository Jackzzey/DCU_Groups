from django.http import JsonResponse
from ..services import get_courses, get_assignments, get_course_groups
from .internal_moodle import internal_only

@internal_only
def courses_view(request):
    return JsonResponse(get_courses(), safe=False)

@internal_only
def assignments_view(request, course_id: int):
    return JsonResponse(get_assignments(course_id), safe=False)

@internal_only
def groups_view(request, course_id: int):
    return JsonResponse(get_course_groups(course_id), safe=False)
