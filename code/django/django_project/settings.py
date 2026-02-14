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
os.makedirs(os.path.join(BASE_DIR, "static"), exist_ok=True)

# don't run with debug turned on in production!
DEBUG = env("DEBUG")
SECRET_KEY = env("DJANGO_SECRET_KEY")
MOODLE_SECRET = env("MOODLE_SECRET")
MOODLE_BASE_URL = env("MOODLE_BASE_URL")
MOODLE_TOKEN = env("MOODLE_TOKEN")
MOODLE_INTERNAL_ONLY = True

print(f"DEBUG = {DEBUG}")

ALLOWED_HOSTS = ['dcu-groups.eu', 'www.dcu-groups.eu', '37.27.91.96', 'server']

print(f"ALLOWED_HOSTS = {ALLOWED_HOSTS}")


INSTALLED_APPS = [
    "django_app",
    "moodle_integration",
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

CORS_ALLOWED_ORIGINS = [
    "https://dcu-groups.eu",
    "https://www.dcu-groups.eu",
    "https://groups-6627d.web.app",
    "https://groups-6627d.firebaseapp.com",
]
CORS_ALLOW_CREDENTIALS = True
CORS_ALLOW_CREDENTIALS = True

CSRF_TRUSTED_ORIGINS = [
    "http://37.27.91.96",
    "http://37.27.91.96:8000",
    "http://localhost:8080",
    "http://localhost:8082",
    "http://moodle-app:8080",
    "http://server:8080",
    "http://server:8082",
    "https://dcu-groups.eu",
    "https://www.dcu-groups.eu",
    "https://groups-6627d.web.app",
    "https://groups-6627d.firebaseapp.com",
]

if not DEBUG:
    # Security settings for production
    SECURE_BROWSER_XSS_FILTER = True
    SECURE_CONTENT_TYPE_NOSNIFF = True
    X_FRAME_OPTIONS = "DENY"
    SECURE_PROXY_SSL_HEADER = ('HTTP_X_FORWARDED_PROTO', 'https')

    SECURE_SSL_REDIRECT = True  # Set to True if using HTTPS
    SESSION_COOKIE_SECURE = True  # Set to True if using HTTPS
    CSRF_COOKIE_SECURE = True  # Set to True if using HTTPS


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
