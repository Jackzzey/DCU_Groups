import os
import django
from channels.routing import ProtocolTypeRouter, URLRouter
from django.core.asgi import get_asgi_application

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "django_project.settings")
django.setup()

from django_app.auth.firebase import FirebaseAuthMiddleware
from django_app.urls import websocket_urlpatterns

application = ProtocolTypeRouter({
    "http": get_asgi_application(),
    "websocket": FirebaseAuthMiddleware(
        URLRouter(websocket_urlpatterns)
    ),
})