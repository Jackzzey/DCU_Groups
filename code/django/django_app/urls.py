from django.urls import path, include

urlpatterns = [
    path("users/", include("django_app.users.urls")),
]
