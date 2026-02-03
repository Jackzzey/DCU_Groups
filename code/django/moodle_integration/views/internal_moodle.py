from django.http import JsonResponse
from django.conf import settings
from functools import wraps


def internal_only(view_func):
    @wraps(view_func)
    def _wrapped(request, *args, **kwargs):
        if not getattr(settings, "MOODLE_INTERNAL_ONLY", False):
            return JsonResponse({"error": "Forbidden"}, status=403)
        return view_func(request, *args, **kwargs)

    return _wrapped
