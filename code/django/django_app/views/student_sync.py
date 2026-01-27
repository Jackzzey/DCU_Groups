# myapp/views/student_sync.py

import json
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.db import transaction
from django.conf import settings

from ..models import Student 


@csrf_exempt
def sync_students_view(request):
    """Endpoint for Moodle to POST student data for grouping."""
    if request.method != "POST":
        return JsonResponse(
            {"status": "error", "message": "Method not allowed"},
            status=405,
        )
    auth_header = request.headers.get("X-Moodle-Token")
    expected_secret = settings.MOODLE_SHARED_SECRET 

    if auth_header != expected_secret:
        return JsonResponse(
            {"status": "error", "message": "Forbidden"},
            status=403,
        )

    try:
        data = json.loads(request.body)
        course_id = data.get("course_id")
        students_list = data.get("students", [])

        if not course_id or not students_list:
            return JsonResponse(
                {"status": "error", "message": "Missing data"},
                status=400,
            )
        with transaction.atomic():
            for s in students_list:
                Student.objects.update_or_create(
                    external_id=s["id"],
                    defaults={
                        "fullname": s["name"],
                        "email": s["email"],
                        "moodle_course_id": course_id,
                    },
                )

        return JsonResponse(
            {
                "status": "success",
                "received": len(students_list),
                "course": course_id,
            }
        )

    except json.JSONDecodeError:
        return JsonResponse(
            {"status": "error", "message": "Invalid JSON"},
            status=400,
        )
    except Exception as exc:
        return JsonResponse({"status": "error", "message": str(exc)}, status=500)
