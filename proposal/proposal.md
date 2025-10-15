# School of Computing  

CSC1049 Year 3 Project Proposal

# SECTION A

## Project Title

DCU Groups

|     | **Name** | **ID Number** |
| --- | --- | --- |
| **Student 1** | Jack McMahon | 23444154 |
| **Student 2** | Ryan McGoldrick | 23510029 |

**Staff Member Consulted:** Gerard Marks

## Project Description

### 1\. Introduction

Forming teams for group projects is a recurring challenge in university courses. While allowing students to organise their own groups can encourage communication and independence, it can lead to problems such as unbalanced groups, isolated students, and increased lecturer workload.

DCU Groups proposes a solution: a platform that automates and simplifies the process of creating student groups, balancing student preferences with lecturer constraints to ensure fair, effective, and efficient group formation.

### 2\. Project Overview

Our application is a grouping platform designed specifically for Dublin City University. It automates the creation of project groups by using data such as:

- Student preferences (e.g., desired teammates or people to avoid),
- Lecturer-defined constraints (e.g., group size limits, skill distribution),
- Optional attributes (e.g., timetable compatibility, performance metrics, or past collaboration history).

The system uses algorithmic clustering and hedonic game theory-inspired methods to generate stable and constrained groupings that prefer overall satisfaction and fairness.

DCU Groups will have group chats and group calendars to assist students with group activities.

### 3\. Goals

The key goals of DCU Groups are:

- **Automate group formation** to reduce administrative work for lecturers and teaching assistants.
- **Promote fairness and efficiency** by respecting both students' preferences and project constraints.
- **Prevent isolated students** by ensuring every student is assigned to a team.
- **Support customisation** so lecturers can define rules specific to their module or a project.
- **Promote collaboration** by forming compatible teams and providing a start to communication.

### 4\. Features/Functions

|     | **Description** |
| --- | --- |
| **Automated Group Generation** | Students are added to teams using algorithms that balance preferences, fairness and project constraints. |
| **Preference-Based Matching** | Students can indicate preferred teammates, skill levels, or scheduling needs. |
| **Group Messaging** | Students can message group mates in-app. |
| **Shared Calendar** | Meetings and assignment deadlines can be added to a shared group calendar. |
| **Constraint Handling** | Lecturers can define must-link and cannot-link relationships, enforce group sizes, and ensure skill diversity within groups. |
| **Real-Time Adjustment** | Groups can be remade or fine-tuned as new data becomes available. |
| **Dashboard** | A simple, intuitive dashboard for both students and lecturers/teaching assistants. |
| **Reporting and Export Tools** | Ability to export final group lists for use in Loop or other university systems. |

### 5\. Technical Overview

DCU Groups will be a client-server application with a Flutter frontend and a Django REST API backend. The backend will communicate with a database implemented using PostgreSQL. User authentication will be handled by Firebase.

**Grouping Algorithm**

Students will be modelled as players in a hedonic game. Our app will use a greedy, local search approach to attempt to find core stable groups (groups where no subset of students would rather be in another group). The system will support incremental re-computation, allowing groups to be rebalanced as new students join or data changes.

**Data Flow**

- Students submit their preferences and skills via the frontend.
- Lecturers define grouping constraints and start group formation.
- The backend processes input data through the grouping algorithm.
- Results are stored in the database and presented to both students and lecturers via the frontend interface.
- Groups are optionally linked to in-app messaging and a shared calendar for ongoing collaboration.
- Students can optionally rate their experience, which will then be used in the grouping algorithm in the future.

### 6\. Expected Impact

By introducing **DCU Groups**, the university can expect:

- Reduced lecturer workload for managing teams.
- Improved student satisfaction through preference-respecting group formation.
- More balanced, productive, and collaborative teams.
- A scalable system that can be reused across multiple modules and faculties.

## Division of work

| **Jack McMahon** | **Ryan McGoldrick** | **Together** |
| --- | --- | --- |
| Hedonic Alg - Coalition constraints | Hedonic Alg - Preference Matching | Research on hedonic systems |
| Django REST API | Flutter front end application | REST API Documentation |
|     |     | Database design |

## Programming Languages

| **Language** | **Usage** |
| --- | --- |
| Dart | A UI focused language intended for making multi-platform applications. This will be used for the frontend. |
| Python | We are using Django, a python framework, for our backend REST API. It is framework we have experience with. |

## Programming Tools

| **IDE(s)** | Visual Studio Code |
| --- | --- |
| **Backend Server** | Django, for REST API, PostgreSQL communication. |
| **Frontend Framework** | Flutter SDK, for cross-platform apps |
| **Emulation** | Android SDK |
| **Containerisation** | Docker |
| **Deployment Platform(s)** | Google App Engine, Firebase |
| **Auth Service** | Firebase |

## Learning Challenges

- Flutter, its language Dart and Material3 components.
- Greedy local-search and optimisations/heuristics required to provide responsive results e.g., multi-threading in python for performance.
- Setting up automated build, test, and deployment pipelines for both backend (Django REST API) and frontend (Flutter) to ensure consistent, reliable releases.

## Hardware / Software Platform

Developing on laptops with Windows and Ubuntu WSL, using Flutter for the front end, Django for the backend and SQLite3 for the database.

Application development will target Windows, Ubuntu, Android and the Web.

## Special Requirements

No extra special requirements.