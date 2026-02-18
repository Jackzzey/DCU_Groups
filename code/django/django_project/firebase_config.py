import firebase_admin
from firebase_admin import credentials
import os

_firebase_initialized = False

def initialize_firebase():
    global _firebase_initialized
    if not _firebase_initialized and not firebase_admin._apps:
        try:
            firebase_key_path = os.path.join(os.path.dirname(__file__), '..', 'firebase-key.json')
            if os.path.exists(firebase_key_path):
                cred = credentials.Certificate(firebase_key_path)
                firebase_admin.initialize_app(cred)
                _firebase_initialized = True
                print("Firebase initialized successfully")
            else:
                print(f"Warning: Firebase key not found at {firebase_key_path}")
        except Exception as e:
            print(f"Warning: Failed to initialize Firebase: {e}")
    return _firebase_initialized