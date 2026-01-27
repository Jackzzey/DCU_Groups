import firebase_admin
from firebase_admin import credentials

cred = credentials.Certificate("firebase-key.json")
if not firebase_admin._apps:  # only initialize if no apps exist
    firebase_admin.initialize_app(cred)

from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent

import environ

env = environ.Env(
    DEBUG=(bool, False),
)
environ.Env.read_env(BASE_DIR / ".env")


import os

STATIC_URL = "/static/"
STATIC_ROOT = os.path.join(BASE_DIR, "staticfiles")
STATICFILES_DIRS = [
    os.path.join(BASE_DIR, "static"),
]
os.makedirs(os.path.join(BASE_DIR, 'static'), exist_ok=True)

# don't run with debug turned on in production!
DEBUG = env("DEBUG")
SECRET_KEY = env("DJANGO_SECRET_KEY")
MOODLE_SHARED_SECRET = env("MOODLE_SECRET")

print(f"DEBUG = {DEBUG}")

# needs changing
ALLOWED_HOSTS = [
    "revtrov-pc.tailcdc80.ts.net",
    "revtrov-pc.tailcdc80.ts.net:8082",
    "localhost",
    "localhost:8082",
    "127.0.0.1",
    "127.0.0.1:8082",
    "server",
    "server:8082",
    "django-server",
    "django-server:8082",
    "moodle-app",
    "moodle-app:80",
    "moodle",
    "moodle:8080",
    "172.20.0.3",
    "172.20.0.3:8082",
    "172.20.0.2",
    "172.20.0.2:80",
    "*",
]

print(f"ALLOWED_HOSTS = {ALLOWED_HOSTS}")


INSTALLED_APPS = [
    "django_app",
    "corsheaders",
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
    "rest_framework",
    "drf_yasg",
]

AUTH_USER_MODEL = "django_app.User"

MIDDLEWARE = [
    "corsheaders.middleware.CorsMiddleware",
    "django.middleware.security.SecurityMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
]

ROOT_URLCONF = "django_project.urls"

TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.debug",
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
            ],
        },
    },
]

WSGI_APPLICATION = "django_project.wsgi.application"
print(env.db())
DATABASES = {"default": env.db()}

AUTH_PASSWORD_VALIDATORS = [
    {
        "NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.MinimumLengthValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.CommonPasswordValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.NumericPasswordValidator",
    },
]

LANGUAGE_CODE = "en-us"
TIME_ZONE = "UTC"
USE_I18N = True
USE_TZ = True


DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"

REST_FRAMEWORK = {
    "DEFAULT_AUTHENTICATION_CLASSES": (
        "django_app.auth.firebase.FirebaseAuthentication",
    ),
    "DEFAULT_PERMISSION_CLASSES": ("rest_framework.permissions.IsAuthenticated",),
}

CORS_ALLOW_ALL_ORIGINS = True  # needs changing
CORS_ALLOW_CREDENTIALS = True

CSRF_TRUSTED_ORIGINS = [
    "http://localhost:8080",
    "http://localhost:8082",
    "http://127.0.0.1:8080",
    "http://127.0.0.1:8082",
    "http://moodle-app:80",
    "http://moodle:8080",
    "http://moodle:8082",
    "http://server:8080",
    "http://server:8082",
    "http://django-server:8082",
    "http://revtrov-pc.tailcdc80.ts.net:8080",
    "http://revtrov-pc.tailcdc80.ts.net:8082",
]

if not DEBUG:
    # Security settings for production
    SECURE_BROWSER_XSS_FILTER = True
    SECURE_CONTENT_TYPE_NOSNIFF = True
    X_FRAME_OPTIONS = "DENY"

    SECURE_SSL_REDIRECT = False  # Set to True if using HTTPS
    SESSION_COOKIE_SECURE = False  # Set to True if using HTTPS
    CSRF_COOKIE_SECURE = False  # Set to True if using HTTPS


class DebugMiddleware:
    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        print(f"\n=== REQUEST DEBUG ===")
        print(f"Host header: {request.get_host()}")
        print(f"Path: {request.path}")
        print(f"ALLOWED_HOSTS contains host: {request.get_host() in ALLOWED_HOSTS}")
        print(f"Full ALLOWED_HOSTS: {ALLOWED_HOSTS}")
        print("=====================\n")

        response = self.get_response(request)
        return response


MIDDLEWARE.insert(0, "django_project.settings.DebugMiddleware")

import logging

LOGGING = {
    "version": 1,
    "disable_existing_loggers": False,
    "handlers": {
        "console": {
            "class": "logging.StreamHandler",
        },
    },
    "root": {
        "handlers": ["console"],
        "level": "DEBUG",
    },
}
