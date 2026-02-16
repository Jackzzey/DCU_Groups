from django.http import JsonResponse
from ..services.moodle_assignments import *
from ..services.moodle_groupings import *
from ..services.moodle_groups import *
from ..services.moodle_user_and_courses import *
from .internal_moodle import internal_only
from django.views.decorators.http import require_http_methods
from django_app.models import Grouping
from django_app.serializers import GroupSerializer
import json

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
def course_groups_view(request, course_id: int):
    return JsonResponse(get_course_groups(course_id), safe=False)

@internal_only
def assignment_groups_view(request, course_id: int, assignment_id: int):
    try:
        grouping = Grouping.objects.prefetch_related('groups').get(assignment_id=assignment_id)
        groups = grouping.groups.all()

        if groups.exists():
            serializer = GroupSerializer(groups, many=True)
            return JsonResponse(serializer.data, safe=False)
    except Grouping.DoesNotExist:
        pass

    return JsonResponse(get_assignment_groups(course_id, assignment_id), safe=False)

@internal_only
def courses_groupings_view(request, course_id: int):
    return JsonResponse(get_course_groupings(course_id), safe=False)

@internal_only
def grouping_view(request, grouping_id: int):
    return JsonResponse(get_grouping(grouping_id), safe=False)


@internal_only
@require_http_methods(["POST"])
def create_group_view(request):
    try:
        data = json.loads(request.body)
        course_id = data.get("course_id")
        group_name = data.get("name")
        description = data.get("description", "")

        if not course_id or not group_name:
            return JsonResponse(
                {"error": "course_id and name are required"}, status=400
            )

        group_id = create_group(course_id, group_name, description)

        if group_id:
            return JsonResponse({"success": True, "group_id": group_id}, status=201)
        else:
            return JsonResponse({"error": "Failed to create group"}, status=500)
    except json.JSONDecodeError:
        return JsonResponse({"error": "Invalid JSON"}, status=400)
    except Exception as e:
        return JsonResponse({"error": str(e)}, status=500)


@internal_only
@require_http_methods(["POST"])
def add_members_view(request, group_id: int):
    try:
        data = json.loads(request.body)
        user_ids = data.get("user_ids", [])

        if not user_ids or not isinstance(user_ids, list):
            return JsonResponse(
                {"error": "user_ids must be a non-empty list"}, status=400
            )

        success = add_group_members(group_id, user_ids)

        if success:
            return JsonResponse(
                {"success": True, "message": "Members added successfully"}
            )
        else:
            return JsonResponse({"error": "Failed to add members"}, status=500)
    except json.JSONDecodeError:
        return JsonResponse({"error": "Invalid JSON"}, status=400)
    except Exception as e:
        return JsonResponse({"error": str(e)}, status=500)


@internal_only
@require_http_methods(["POST"])
def remove_members_view(request, group_id: int):
    try:
        data = json.loads(request.body)
        user_ids = data.get("user_ids", [])

        if not user_ids or not isinstance(user_ids, list):
            return JsonResponse(
                {"error": "user_ids must be a non-empty list"}, status=400
            )

        success = delete_group_members(group_id, user_ids)

        if success:
            return JsonResponse(
                {"success": True, "message": "Members removed successfully"}
            )
        else:
            return JsonResponse({"error": "Failed to remove members"}, status=500)
    except json.JSONDecodeError:
        return JsonResponse({"error": "Invalid JSON"}, status=400)
    except Exception as e:
        return JsonResponse({"error": str(e)}, status=500)


@internal_only
@require_http_methods(["DELETE"])
def delete_group_view(request, group_id: int):
    try:
        success = delete_groups(group_id)

        if success:
            return JsonResponse(
                {"success": True, "message": "Group deleted successfully"}
            )
        else:
            return JsonResponse({"error": "Failed to delete group"}, status=500)
    except Exception as e:
        return JsonResponse({"error": str(e)}, status=500)


@internal_only
@require_http_methods(["POST"])
def create_grouping_view(request):
    try:
        data = json.loads(request.body)
        course_id = data.get("course_id")
        name = data.get("name")
        description = data.get("description", "")

        if not course_id or not name:
            return JsonResponse(
                {"error": "course_id and name are required"}, status=400
            )

        grouping_id = create_grouping(course_id, name, description)

        if grouping_id:
            return JsonResponse(
                {"success": True, "grouping_id": grouping_id}, status=201
            )
        else:
            return JsonResponse({"error": "Failed to create grouping"}, status=500)
    except json.JSONDecodeError:
        return JsonResponse({"error": "Invalid JSON"}, status=400)
    except Exception as e:
        return JsonResponse({"error": str(e)}, status=500)


@internal_only
@require_http_methods(["POST"])
def assign_group_view(request, grouping_id: int):
    try:
        data = json.loads(request.body)
        group_id = data.get("group_id")

        if not group_id:
            return JsonResponse({"error": "group_id is required"}, status=400)

        success = assign_group_to_grouping(grouping_id, group_id)

        if success:
            return JsonResponse(
                {"success": True, "message": "Group assigned to grouping successfully"}
            )
        else:
            return JsonResponse(
                {"error": "Failed to assign group to grouping"}, status=500
            )
    except json.JSONDecodeError:
        return JsonResponse({"error": "Invalid JSON"}, status=400)
    except Exception as e:
        return JsonResponse({"error": str(e)}, status=500)


@internal_only
@require_http_methods(["POST"])
def remove_group_view(request, grouping_id: int):
    try:
        data = json.loads(request.body)
        group_id = data.get("group_id")

        if not group_id:
            return JsonResponse({"error": "group_id is required"}, status=400)

        success = remove_group_from_grouping(grouping_id, group_id)

        if success:
            return JsonResponse(
                {"success": True, "message": "Group removed from grouping successfully"}
            )
        else:
            return JsonResponse(
                {"error": "Failed to remove group from grouping"}, status=500
            )
    except json.JSONDecodeError:
        return JsonResponse({"error": "Invalid JSON"}, status=400)
    except Exception as e:
        return JsonResponse({"error": str(e)}, status=500)


@internal_only
@require_http_methods(["DELETE"])
def delete_grouping_view(request, grouping_id: int):
    try:
        success = delete_grouping(grouping_id)

        if success:
            return JsonResponse(
                {"success": True, "message": "Grouping deleted successfully"}
            )
        else:
            return JsonResponse({"error": "Failed to delete grouping"}, status=500)
    except Exception as e:
        return JsonResponse({"error": str(e)}, status=500)
