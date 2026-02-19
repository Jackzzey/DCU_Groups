"""
Views called by the Moodle block_groupmanager plugin. see plugins/groupmanager
"""
from functools import wraps

from django.conf import settings
from django.db import transaction
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_http_methods

from django_app.models import Grouping, GroupingSettings
import json


def _moodle_secret_required(view_func):
    """force use of MOODLE_SECRET (set in settings of plugin on moodle)"""
    @wraps(view_func)
    def _wrapped(request, *args, **kwargs):
        expected = getattr(settings, "MOODLE_SECRET", None)
        auth = request.headers.get("Authorization", "")
        token = auth.removeprefix("Bearer ").strip()
        if not expected or token != expected:
            return JsonResponse({"error": "Unauthorized"}, status=401)
        return view_func(request, *args, **kwargs)
    return _wrapped


@csrf_exempt
@_moodle_secret_required
@require_http_methods(["POST"])
def block_save_grouping_settings(request):
    try:
        data = json.loads(request.body)
    except json.JSONDecodeError:
        return JsonResponse({"error": "Invalid JSON"}, status=400)

    assignment_id = data.get("assignment_id")
    course_id = data.get("course_id")
    grouping_id_param = data.get("grouping_id")
    settings_data = data.get("settings", {})

    if not assignment_id:
        return JsonResponse({"error": "assignment_id is required"}, status=400)

    try:
        with transaction.atomic():
            if grouping_id_param:
                try:
                    grouping = Grouping.objects.get(id=int(grouping_id_param))
                    grouping.assignment_id = int(assignment_id)
                    grouping.save(update_fields=["assignment_id"])
                except Grouping.DoesNotExist:
                    return JsonResponse({"error": "Grouping not found"}, status=404)
            else:
                grouping, _ = Grouping.objects.get_or_create(
                    assignment_id=int(assignment_id),
                    defaults={"assignment_id": int(assignment_id)},
                )

            if course_id and not grouping.course_id:
                grouping.course_id = int(course_id)
                grouping.save(update_fields=["course_id"])

            field_map = {
                "max_group_size": int,
                "min_group_size": int,
                "late_joiner_policy": str,
                "auto_group_after_enrollment": bool,
                "professional_networking": bool,
                "heterogeneous_grouping": bool,
                "allow_recollaboration": bool,
            }
            kwargs = {
                field: converter(settings_data[field])
                for field, converter in field_map.items()
                if field in settings_data and settings_data[field] is not None
            }

            if "enrollment_deadline" in settings_data:
                raw = settings_data["enrollment_deadline"]
                kwargs["enrollment_deadline"] = raw if raw else None

            if hasattr(grouping, "settings"):
                gs = grouping.settings
                for k, v in kwargs.items():
                    setattr(gs, k, v)
                gs.save()
            else:
                gs = GroupingSettings.objects.create(grouping=grouping, **kwargs)

            groups_result = None
            if course_id:
                try:
                    from django_app.services.group_assignment_service import (
                        auto_generate_django_groups,
                    )
                    groups_result = auto_generate_django_groups(
                        grouping_id=grouping.id,
                        course_id=int(course_id),
                    )
                except Exception:
                    pass

            response_data = {
                "success": True,
                "grouping_id": grouping.id,
                "assignment_id": grouping.assignment_id,
                "message": "Settings saved successfully",
            }
            if groups_result:
                response_data["groups_generated"] = groups_result.get("groups_created", 0)

            return JsonResponse(response_data, status=200)

    except Exception as e:
        return JsonResponse({"error": str(e)}, status=500)
