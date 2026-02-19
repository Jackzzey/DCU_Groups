|     |
|-----|

# Table of Contents

# Table of Contents

[0. Table of Contents [1](#table-of-contents)](#table-of-contents)

[1. Introduction [2](#introduction)](#introduction)

[Overview [2](#overview)](#overview)

[Glossary [3](#glossary)](#glossary)

[2. System Architecture [4](#system-architecture)](#system-architecture)

[Architectural overview [4](#architectural-overview)](#architectural-overview)

[Architectural Diagram [4](#architectural-diagram)](#architectural-diagram)

[Architectural Layers [4](#architectural-layers)](#architectural-layers)

[Presentation Layer - Flutter PWA [4](#presentation-layer---flutter-pwa)](#presentation-layer---flutter-pwa)

[Application layer - Django REST API [4](#application-layer---django-rest-api)](#application-layer---django-rest-api)

[Data Layer - PostgreSQL [5](#data-layer---postgresql)](#data-layer---postgresql)

[External services [5](#external-services)](#external-services)

[Firebase Authentication [5](#firebase-authentication)](#firebase-authentication)

[Loop/Moodle integration [5](#loopmoodle-integration)](#loopmoodle-integration)

[Component interaction [6](#component-interaction)](#component-interaction)

[Deployment Infrastructure [6](#deployment-infrastructure)](#deployment-infrastructure)

[Architectural Evolution Initial vs Final architecture changes [7](#architectural-evolution-initial-vs-final-architecture-changes)](#architectural-evolution-initial-vs-final-architecture-changes)

[High-Level Design [7](#high-level-design)](#high-level-design)

[Overview [7](#overview-1)](#overview-1)

[System context Model [7](#system-context-model)](#system-context-model)

[External actors [7](#external-actors)](#external-actors)

[System boundary [7](#system-boundary)](#system-boundary)

[Backend Component Design [7](#backend-component-design)](#backend-component-design)

[Group allocation design [8](#group-allocation-design)](#group-allocation-design)

[Database Relationships [8](#database-relationships)](#database-relationships)

[Design evolution [8](#design-evolution)](#design-evolution)

[Problems and Resolution [9](#problems-and-resolution)](#problems-and-resolution)

[Group Allocation Complexity [9](#group-allocation-complexity)](#group-allocation-complexity)

[Problem [9](#problem)](#problem)

[Resolution [9](#resolution)](#resolution)

[Firebase Authentication [9](#firebase-authentication-1)](#firebase-authentication-1)

[Problem [9](#problem-1)](#problem-1)

[Resolution [10](#resolution-1)](#resolution-1)

[Fetching Data from Moodle [10](#fetching-data-from-moodle)](#fetching-data-from-moodle)

[Problem [10](#problem-2)](#problem-2)

[Resolution [10](#resolution-2)](#resolution-2)

[Frontend-Backend Synchronisation [10](#frontend-backend-synchronisation)](#frontend-backend-synchronisation)

[Problem [10](#problem-3)](#problem-3)

[Resolution [10](#resolution-3)](#resolution-3)

[Testing, Environment Consistency and CI/CD [11](#testing-environment-consistency-and-cicd)](#testing-environment-consistency-and-cicd)

[Problem [11](#problem-4)](#problem-4)

[Resolution [11](#resolution-4)](#resolution-4)

[Overall impact [11](#overall-impact)](#overall-impact)

[Installation Guide [11](#installation-guide)](#installation-guide)

[Accessing the application [11](#accessing-the-application)](#accessing-the-application)

[Live Deployment [11](#live-deployment)](#live-deployment)

[Production Deployment Environment [12](#production-deployment-environment)](#production-deployment-environment)

[Development environment (Local installation) [12](#development-environment-local-installation)](#development-environment-local-installation)

[System requirements [12](#system-requirements)](#system-requirements)

[Steps of installation [12](#steps-of-installation)](#steps-of-installation)

# Introduction

## Overview

DCU Groups is an application developed to automate and optimise the formation of student project groups within Dublin City University (DCU). The system operates alongside DCU Loop, the university’s Learning Management System (LMS), and is designed to complement existing module management workflows.

The application enables lecturers to define group constraints like group size limits, prevention of re-collaboration between students, and skill-balancing requirements. Then lecturers can choose to randomly assign group members or apply constraints to tailor to the lecturer ideals.

Students submit individual preferences, including preferred teammates, students to avoid, and relevant skills. These inputs are processed by the backend grouping algorithm, which generates allocations that aim to maximise fairness, constraint satisfaction, and overall preference alignment.

Where permitted by the lecturer, students may form their own groups prior to an allocation deadline. If group formation is incomplete by the specified deadline, the system automatically generates group assignments using the defined constraints and submitted preferences.

Once groups are finalised, students manage collaboration within the application through an integrated group messaging system and shared calendar. All project-related information and group membership details are accessible through the platform.

## Glossary

**DCU Groups**\
The complete system put together including frontend, backend, database, and external integrations.

**Application**\
The Flutter client user interface used by students and lecturers to interact with the system.

**Group Allocation Engine**\
The backend algorithm responsible for generating groups based on constraints from the lecturer and preferences from the students.

**Backend\**
The Django REST API server responsible for all the business logic, authentication of all the users, and interaction with the database.

**Constraint**\
A set of rules that are defined by the lecturer that must be satisfied during group formation (e.g., group size limits, No student choice).

**Firebase Authentication**\
The third-party authentication service used to validate DCU Google accounts and issue secure ID tokens.

**JWT (JSON Web Token)**\
A digitally signed token issued by Firebase used to authenticate users in API requests.

**PostgreSQL**\
The relational database system

**REST API**\
A stateless HTTP-based interface used for communication between the frontend and backend.

**Loop**\
A stateless HTTP-based interface used for communication between the frontend and backend.

# 

# 

# System Architecture

## Architectural overview

DCU Groups follows a server architecture consisting of three tiers:

1.  Presentation layer (Flutter)

2.  Application Layer (Django)

3.  Data Layer (PostgreSQL Database)

External services like the Firebase authentication and the DCU Loop are integrated as independent service providers which the application uses.

## Architectural Diagram 

User → Flutter App → Django REST API → PostgreSQL\
           ↘ Firebase Auth

## Architectural Layers

### Presentation Layer - Flutter PWA 

The fronted is implemented using flutter and deployed as a progressive web application (PWA).

#### Responsibilities:

1.  User authentication initiation

2.  Preference submission

3.  Displaying generated groups

4.  Messaging and calendar interfaces

5.  REST API communication

6.  WebSocket communication (if implemented)

#### Design rationale

Futter was chosen to ensure Cross-platform compatibility (Web, android, desktop), consistent UI, reduced duplication of codebase and rapid ui integration. The front-end contains no business logic related to grouping. All the allocation of groups is handled on the server side to preserve integrity and prevent tampering.

### Application layer - Django REST API 

The backend is implemented using Django and Django REST Framework.

#### Responsibilities:

1.  Firebase JWT verification

2.  Assess control is based on the role of a user (student/lecturer)

3.  Validation of both the lecturer and student’s preferences

4.  Group allocation engine execution

5.  API endpoint exposure

#### Design rationale

Django was selected due to its strong ORM support (object related mapping), mature rest framework and clear modular app structure. The grouping engine is encapsulated in a dedicated service module to maintain separation of concerns between Api layer, Business logic and data access.

### Data Layer - PostgreSQL

Persistent data is stored in PostgreSQL.

#### Responsibilities:

1.  User records

2.  Module data

3.  Preferences

4.  Groups

5.  Messages

6.  Calendar events

#### Design rationale

PostgreSQL was selected over SQLite (used in early development) because it had better concurrency support, ACID compliance, Improved indexing, Scalability for large student cohorts and for its production-readiness.

## External services

### Firebase Authentication

Handles identity verification via DCU Google accounts.

Design Advantage:

- Offloads all the authentication complexity away from the application

- Provides secure token-based authentication

- Reduces security implementation risk

### Loop/Moodle integration

Gathers all the user module information, user’s role in the module and project information using a service user on Moodle with certain permissions to access information.

Responsibilities

1.  Synchronizes academic data with application

2.  Ensures role-based access control aligns with official module data

3.  Maintains consistency between records and system access.

4.  Keep all module information separate from the application and keeps up to date with any changes accordingly.

Design Advantage

- Eliminates manual module registration

- Ensure role accuracy using DCU official data

- Prevents role-based privilege errors

## Component interaction

The system interaction flow is as follows:

1.  User authenticates via Firebase.

2.  Firebase issues JWT token.

3.  Flutter sends token with API requests.

4.  Django verifies token.

5.  Django processes request.

6.  Database transaction occurs.

7.  Response returned to frontend.

All communication occurs over HTTPS.

## Deployment Infrastructure

In the final implementation the backend was deployed to a cloud-based virtual private server hosted on Hetzner Cloud. The deployment environment consisted of:

- Ubuntu Linux server

- Docker container

- PostgreSQL database

- Reverse proxy configuration (Nginx)

- HTTPS configuration

This allowed the system to be tested in a real production-like environment rather than a solely in local development.

Deploying to Hetzner enabled:

- Remote access for testing

- Multi-user validation

- Performance evaluation under realistic conditions

- Environment separation between development and production

## Architectural Evolution Initial vs Final architecture changes

<table style="width:100%;">
<colgroup>
<col style="width: 99%" />
</colgroup>
<thead>
<tr>
<th><table style="width:96%;">
<colgroup>
<col style="width: 15%" />
<col style="width: 16%" />
<col style="width: 29%" />
<col style="width: 34%" />
</colgroup>
<thead>
<tr>
<th><strong>Aspect</strong></th>
<th><strong>Initial Design</strong></th>
<th><strong>Final Design</strong></th>
<th><strong>Improvement</strong></th>
</tr>
</thead>
<tbody>
<tr>
<td>Database</td>
<td>SQLite</td>
<td>PostgreSQL</td>
<td>Scalability, concurrency</td>
</tr>
<tr>
<td>Allocation</td>
<td>Random</td>
<td>constraint-validated</td>
<td>Fairness, efficiency</td>
</tr>
<tr>
<td>Deployment</td>
<td>Local</td>
<td>Dockerised, cloud-hosted</td>
<td>Maintainability, reproducibility</td>
</tr>
<tr>
<td>Permissions</td>
<td>None</td>
<td>Role-based middleware</td>
<td>Security</td>
</tr>
</tbody>
</table></th>
</tr>
</thead>
<tbody>
</tbody>
</table>

## 

# High-Level Design

## Overview

This section describes the internal structural design of DCU Group focusing on component interaction, data modelling and system behaviours. The system is structured around domain-specific model modules rather than one single model that covers all. This improves maintainability, separation of concerns, and scalability.

The main system domains are:

1.  User Management

2.  Friendship & Requests

3.  Group Management

4.  Availability & Skills

5.  Collaboration (Calendar)

## System context Model

### External actors

1.  Student

2.  Lecturer

3.  Firebase Authentication Service

4.  Moodle Authentication service

### System boundary

The system includes a Rest API, allocation engine, constraints validator, database, chat and calendar. External systems like Firebase and Loop operate outside the system boundary but interact via interfaces.

## 

## Backend Component Design

| **Domain** | **Responsibilities** | **Design Decision** |
|----|----|----|
| User | Firebase verification, user profiles, role management | Delegated authentication to Firebase, Django handles authorization |
| Friendship | Track friendships, past collaborations, preferences | Supports both manual and algorithmic group formation |
| Availability | Store schedules, time-slot compatibility | Supports compatibility-based group formation |
| Skills | Categorize student abilities | Supports skill-balancing constraints |
| Group | Creation, membership, constraints, allocation status | Groups form basis of collaboration |
| Requests | Join requests, manual grouping | Enables permitted manual group formation |
| Calendar | Group events, scheduling, deadlines | Each event linked to a specific group |

## Group allocation design

When automatic grouping is triggered:

1.  Gather lecturer constraints

2.  Student data (skills, availability, friendships) is collected.

3.  The allocation algorithm assigns students to groups using constraints from both student and lecturer

4.  Groups are sent to the database.

The allocation logic operates at the service layer and does not happen in Api views. This separation ensures that there is a clean maintainable architecture.

## Database Relationships

The core relationships are:

- User can belong to multiple groups

- Group contains multiple users

- User can have multiple friends

- Group can have multiple calendar events

- A request links a user to a group

## Design evolution

In the initial design, models where all in one file and grouping logic was less maintainable.

In the final implementation:

- Models were separated into domain-specific files

- Allocation logic was moved to service layer

- Additional domains like requests, availability and calendar were added.

- The system became more scalable and modular.

# 

# Problems and Resolution 

During the design and implementation of DCU Groups, several challenges were experienced. This section outlines the most significant issues and the steps taken to resolve them.

## Group Allocation Complexity

### Problem

The initial implementation of the group allocation stated of as random assignment with limited constraints added (friendship preferences and availability). Then additional requirements were introduced increasing complexity of the allocation.

Early versions of the algorithm:

- Did not properly enforce all constraints simultaneously.

- Produced unbalanced groups.

- Would become extremely inefficient as student numbers increased.

### 

### Resolution

The allocation logic was refactored into a dedicated service-layer component separate from API views. The following improvements were implemented:

- Structured allocation process (initialisation to constraint validation to optimisation).

- Greedy assignment heuristics instead of full precomputation

- Final validation before database commitment.

This modular approach improved correctness, maintainability, and performance.

## Firebase Authentication

Integrating Firebase authentication with Django presented challenges, particularly around verifying JWT tokens and maintaining secure API access control.

### Problem

1.  Extracting and validating firebase IDs

2.  Ensuring token verification occurred on every protected request.

3.  Mapping authenticated users to internal database records.

4.  Preventing unauthorized access due to improper middleware configuration

### Resolution

The following measures was created to validate Firebase tokens using Firebase

- JWT verification middleware was created to validate Firebase tokens using Firebase public keys.

- Token validation was enforced on all protected routes.

- Role-based access checks were added after authentication validation.

## Fetching Data from Moodle

### Problem

We originally gathered the student information from Moodle using a block Moodle plugin, but this was not Moodle’s recommended API integration protocol and this behaviour did not align with the intended design of DCU Groups as a semi-autonomous grouping platform.

1.  There was no background synchronization of student data

2.  Users’ information could only be retrieved when users were actively logged into Moodle

3.  Limited automation capabilities

We used Moodle rest framework of using a service user with permission to get the student information.

### Resolution

The integration approach was changed to use Moodle REST API framework with a dedicated service user account. A service user account with the appropriate permissions was applied withing Moodle to:

1.  Access enrolled student list

2.  Retrieve module participant data

3.  Perform data synchronization without requiring active user login sessions

This in turn enabled background data synchronization and decoupling of Moodle session state from system functionality.

## Frontend-Backend Synchronisation

### Problem

During development, mismatches between flutter expectation and Django responses caused integration issues. This included missing fields and incorrect JSON structure.

### Resolution

1.  Api serializers were standardised

2.  Clear response formats were documented

3.  Error handling was added to both frontend and backend

## Testing, Environment Consistency and CI/CD

### Problem

As development progressed, inconsistencies began to emerge between local development environments for example:

- Database configurations

- Dependencies

- Environment variables

This were all caused by running the backend on different machines. This is particularly problematic in a two-person project where development occurred on separate systems. The project lacked a standardised deployment environment, automated test execution, reproducible build process.

### Resolution

To address these issues, Docker was introduced to containerise the backend service and database and gitlab CI/ CD piplines for automated build and deployment.

This ensured:

1.  Automated testing

2.  Containerised deployment

3.  Reproducible environments

4.  Faster development cycles

## Overall impact

The challenges encountered during development significantly improved the architectural maturity of the system. Each problem led to stronger modularity, better scalability, and improved security practices, resulting in a production ready academic group management platform.

# Installation Guide

## Accessing the application

### Live Deployment

The production version of DCU groups is available at:

<https://groups-6627d.web.app/>

Students and lecturers can assess the system directly via this url without needing to run anything locally.

## Production Deployment Environment

The system was deployed on a Hetzner cloud virtual server. The backend and database were containerised using docker to ensure environment consistency. The steps we took to apply.

Installing docker on the server

Pulling the application repository

Building docker containers

Configuring environment variable securely

Running the containers

## Development environment (Local installation) 

### System requirements

Before installing DCU Groups locally you must ensure the following software is installed:

Docker (v24 or higher)

Docker compose

Flutter SDK 3.x

Git

### Steps of installation

Run the following commands

git clone https://gitlab.computing.dcu.ie/mcgoldr6/2026-csc1049-dcugroupfinder.git

cd 2026-csc1049-dcugroupfinder

Configure environment variables (.env) for backend and database.

(These go in the code/Django folder)

Build and Run application

docker-compose up -build

After starting the backend and Moodle instance via docker you must run the flutter fronted separately

cd dcu_groups

flutter run -d web-server --web-port=5243

Access the application via http://localhost:8000 (backend) and Flutter PWA frontend http://localhost:5243.

Stopping application

Moodle is located at http://localhost:8080

docker-compose down

And to stop the flutter, on the command line you have flutter running type the letter q.
