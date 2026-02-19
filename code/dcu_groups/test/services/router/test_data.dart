const test_data = {
  "appRedirect": [
    {
      "name": "unauthenticated dashboard -> login",
      "location": "/dashboard",
      "firebase": false,
      "server": false,
      "expected": "/login",
    },
    {
      "name": "firebase only dashboard -> setup",
      "location": "/dashboard",
      "firebase": true,
      "server": false,
      "expected": "/user/setup/identity",
    },
    {
      "name": "authenticated dashboard allowed",
      "location": "/dashboard",
      "firebase": true,
      "server": true,
      "expected": null,
    },
    {
      "name": "authenticated visiting login -> dashboard",
      "location": "/login",
      "firebase": true,
      "server": true,
      "expected": "/dashboard",
    },
    {
      "name": "firebase only visiting login -> setup",
      "location": "/login",
      "firebase": true,
      "server": false,
      "expected": "/user/setup/identity",
    },
    {
      "name": "setup route without firebase -> login",
      "location": "/user/setup/identity",
      "firebase": false,
      "server": false,
      "expected": "/login",
    },
    {
      "name": "setup route with firebase allowed",
      "location": "/user/setup/identity",
      "firebase": true,
      "server": false,
      "expected": null,
    },
  ],
};
