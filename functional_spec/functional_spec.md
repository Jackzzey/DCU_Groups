**CS1049**

**Ryan Mc Goldrick**

**23510029**

**Jack McMahon**

**23444154**

**Software Requirements**

**Specification**

**Document**

**Version: (1)**

**Date: (28/11/2025)**

# Table of Contents

0 Table of Contents 2

1 Introduction 6

1.1 Purpose 6

1.2 Overview 6

1.3 Business Context 6

1.4 Glossary 6

1.5 Document Overview 7

1.5.1 Section 2 - System Overview 7

1.5.2 Section 3 - Specific Requirements 7

1.5.3 Section 4 - System Architecture 7

1.5.4 Section 5 - High-Level Design 7

1.5.5 Section 6 - Preliminary Schedule 8

1.5.6 Section 7 - Appendices 8

2 General Description 8

2.1 Product Perspective 8

2.1.1 System Interfaces 9

2.1.2 Interfaces 9

2.1.3 Hardware Interfaces 9

2.1.4 Software Interfaces 9

2.1.5 Communications Interfaces 11

2.1.6 Memory Constraints 12

2.1.7 Operations 12

2.1.8 Site Adaptation Requirements 13

2.2 Product / System Functions 14

2.3 User Characteristics and Objectives 14

2.3.1 Intended Users 14

2.3.2 Educational Level 14

2.3.3 Technical Expertise 15

2.3.4 Experience with Similar Systems 15

2.3.5 Implications for Design 15

2.4 Operational Scenarios 15

2.4.1 Scenario 1 - Student Joins a Assignment Group 15

2.4.2 Scenario 2 - Lecturer Creating Group Slots 16

2.4.3 Scenario 3 - Student Using Group Chat 16

2.4.4 Scenario 4 - A Student Viewing The Calendar for a Group 17

2.5 Constraints 17

2.5.1 Regulatory Policies 17

2.5.2 Hardware Limitations 17

2.5.3 Interface to Other Applications 17

2.5.4 Parallel Operation 18

2.5.5 Audit Functions 18

2.5.6 Control Functions 18

2.5.7 Higher-Order Language Requirements 18

2.5.8 Signal Handshake Protocols 18

2.5.9 Reliability Requirements 18

2.5.10 Criticality of the Application 18

2.5.11 Safety and Security Considerations 18

2.6 Assumptions and Dependencies 18

2.6.1 Availability of Loop 18

2.6.2 Google OAuth Service Availability 18

2.6.3 Stable Internet Connectivity 19

2.6.4 Supported Mobile Platforms 19

2.6.5 Backend Server Availability 19

2.6.6 PostgreSQL Database Availability 19

2.6.7 Institutional Policies and Data Protection Requirements 19

2.6.8 User Access to Valid Institutional Accounts 19

2.6.9 Device Capability Assumptions 19

2.6.10 Third-Party Library and Framework Stability 19

2.7 Apportioning of Requirements. 20

2.7.1 Integration with other systems that need grouping 20

2.7.2 Customizable Group Assignment Algorithms 20

2.7.3 UI/UX Enhancements 20

3 Specific Requirements 20

3.1 External Interfaces 20

3.1.1 Web Client Interface (Flutter PWA) 20

3.1.2 Authentication Interface (Firebase Authentication + Google OAuth) 21

3.1.3 Loop LMS Plugin Interface 21

3.1.4 Real-Time Messaging Interface (WebSockets) 23

3.1.5 Email Notification Interface (SMTP) 23

3.1.6 Database Interface (Cloud SQL PostgreSQL) 24

3.2 Functional Requirements 24

3.2.1 System Feature 1 - User Authentication 24

3.2.2 System Feature 2 - Moodle Course and Group Synchronization 25

3.2.3 System Feature 3 - Group Creation & Management 26

3.2.4 System Feature 4 - Student View & Participation 27

3.2.5 System Feature 5 - Shared Group Calendar 28

3.2.6 System Feature 6 - Group Discussion Feature 28

3.3 Performance Requirements 29

3.3.1 Static Capacity Requirements 29

3.3.2 Dynamic Performance Requirements 29

3.3.3 Server and Database Performance 30

3.3.4 Availability Requirements 30

3.4 Logical database requirements 30

3.4.1 Data Entities and descriptions 30

3.4.2 Data Relationships 32

3.4.3 Access Requirements 32

3.4.4 Integrity Constraints 32

3.4.5 Data Retention Requirements 33

3.4.6 Data Volume and Frequency of Use 33

3.5 Design Constraints 34

3.5.1 Standards Compliance 34

3.6 Software System Attributes 36

3.6.1 Reliability 36

3.6.2 Availability 36

3.6.3 Security 37

3.6.4 Maintainability 38

3.6.5 Portability 39

3.6.6 Summary 39

4 System Architecture 40

4.1 Architectural Overview 40

4.1.1 Application (Flutter PWA): 40

4.1.2 Server (Django Server on App Engine Flexible Environment): 40

4.1.3 Database (Cloud SQL PostgreSQL): 40

4.1.4 Authentication (Firebase Authentication with Google OAuth): 40

4.1.5 Third-Party Integration: 40

4.2 Component Interaction 41

4.3 External or Reused Components 41

4.4 Design Considerations 41

5 High-Level Design 41

5.1 Architectural Overview 41

5.2 Component Responsibilities 42

5.2.1 Application 42

5.2.2 Server 42

5.2.3 Database 43

5.2.4 External Services 43

5.3 Data Flow Model 43

5.4 Interaction Model 44

5.5 Deployment Model 44

6 Preliminary Schedule 44

6.1.1 Tasks and Dependencies 45

6.1.2 Timeline 45

6.1.3 Resources 45

6.1.4 Gant Chart of Timeline of Project 46

7 Appendices 46

7.1 Issues 46

7.1.1 Grouping Complexity 46

# Introduction

## Purpose

This functional specification is intended to give an overview of our proposed grouping platform DCU Groups. The core functionality of DCU Groups is listed and described in this document. High-level descriptions of how this functionality will be implemented will be detailed below.

## Overview

DCU Groups is the software product defined in this specification. The application will support the creation, management, and discovery of student groups within Dublin City University. This platform will enable users to form groups for academic activities such as coursework and group projects, as well as for events within the University.

The application integrates with the university's LMS, Loop, through a dedicated extension, providing enhanced grouping features which complement, rather than replace, existing LMS functionality. The focus of the application is on simplifying group formation, supporting effective collaboration and improving access to social activities on campus.

## Business Context

This project is developed as part of an academic assignment and is not sponsored. In a real deployment scenario, the system would operate within the digital ecosystem of Dublin City University, working alongside existing platforms such as Loop and Google Workspace. Its role would be to support academic collaboration and student engagement across modules and campus activities. No commercial, organizational, or funding structures apply to this development.

## Glossary

Throughout this document, the following terms are used consistently:

- **DCU Groups**: The software product defined in this specification, referred to as the "**System**."
- **Application**: The frontend of the System implemented in Flutter.
- **LMS**: Dublin City University's Learning Management System.
- **Loop**: DCU's specific implementation of their LMS.
- **Plugin**: The extension developed to integrate the System with Loop.
- **Progressive Web Application (PWA)**: Web-based application installed and used like a native app. Abbreviated as **PWA**. The Application may be referred to as the PWA.
- **Server**: The Django backend component of the System.
- **Database**: The PostgreSQL database connected to the Server.
- **User**: Any person interacting with the Application.
- **Student**: The primary end-user group of the System.
- **Lecturer**: Users with elevated privileges to manage module-specific groups and group constraints.
- **Administrator**: Users responsible for managing Plugin deployment or Server configuration.
- **API**: Application Programming Interface used for communication between components.
- **REST API**: The protocol used by the Server to communicate with the Application and Plugin.
- **OAuth**: The authentication mechanism used via Google Workspace accounts.
- **Environment Variables**: Configuration values used by the Server.
- **External Services**: Google APIs, Firebase services, AssureMemberships API, or any third-party system integrated with the System.
- **Business Logic**: The core functionalities that the System provides may be referred to as the Business Logic.
- **Units**
  - **ms:** millisecond
  - **s:** second
  - **rq/s:** requests per second

Terms defined in the appendix are shown in _italics_.  
Unless otherwise stated, these terms apply throughout the document.

## Document Overview

### Section 2 - System Overview

Describes the DCU Groups from the a customer or end user perspective, outlining the problems the System addresses, the environment it operates within, and the capabilities provided by the Application.

### Section 3 - Specific Requirements

Details the functional and non-functional requirements of the DCU Groups, specifying the behaviours, inputs, outputs, and constraints the System must satisfy.

### Section 4 - System Architecture

Presents a abstracted view of the DCU Groups' structure, showing how functions are distributed across the System's components, modules, and third party integrations. Components that are re-used or come from an external source are highlighted to clarify their dependencies.

### Section 5 - High-Level Design

Describes the overall design of the DCU Groups, including models/diagrams that illustrate the relationships between components, users, and external systems. This may include object models, data flow diagrams, or other representations of the System's structure.

### Section 6 - Preliminary Schedule

This section shows an initial plan for the project, detailing major tasks, dependencies, and timelines which are subject to change. Requirements for hardware, software, and personnel are included, along with PERT or Gantt charts to aid with visualizing the scheduling of the DCU Groups' development.

### Section 7 - Appendices

References and resources to support the SRS are detailed in this section, including the index, and appendices containing sample data formats, background information, and other reference materials.

# General Description

## Product Perspective

Students at DCU often struggle to form groups for coursework, projects, and campus activities. Loop provides only limited support for course-assignment groups, leaving students reliant on informal channels like Discord, WhatsApp, or in-lecture announcements. These methods are inconsistent and often exclude new or isolated students. Lecturer-assigned groups address some needs but limit student choice and operate independently of broader campus activity.

DCU Groups fills this gap with a dedicated, campus-wide platform for forming groups and connecting students. The system is independent but can integrate with Loop for course-related grouping, while also supporting non-academic groups such as clubs and society events.

Compared with informal solutions, DCU Groups centralizes group discovery, reduces reliance on third-party tools, and enables structured matching based on skills, interests, availability, and other preferences. No equivalent university-wide tool exists at DCU, and similar systems elsewhere are not directly applicable. This self-contained application complements, rather than replaces, existing academic systems.

![Group Making System Context Diagram](https://gitlab.computing.dcu.ie/mcgoldr6/2026-csc1049-dcugroupfinder/-/raw/main/functional_spec/images/ctx_diagram.png)
### System Interfaces

#### Google Firebase Authentication Interface

**Purpose:**  
Authenticates users using their DCU Google accounts.

**Functionality Required:**

- Authenticate via DCU Google account.
- Maintain secure login sessions with tokens.
- Provide account information to the Django backend.

**Interface Description:**

- Uses Firebase Authentication with Google's OAuth provider.
- User logs in through their DCU Gmail account, Firebase issues an identification token.
- Django backend validates the token via Firebase Admin SDK.

#### DCU Loop (LMS) Integration Interface

**Purpose:**  
Enable authenticated access from Loop and provide authorized user/course information.

**Functionality Required:**

- Redirect users from Loop to the Application with identifying user information.
- Confirm that a user is an active DCU student or lecturer.
- Access module enrolments if permitted.

**Interface Description:**

- Plugin provides a token or metadata on redirect.
- The app validates this against the user's Firebase-authenticated Google account to ensure match.
- Plugin may expose endpoints for basic user information or enrolment data.

#### Django Email Service Interface

**Purpose:**  
Handle email-based notifications for invites, updates, and confirmations.

**Functionality Required:**

- Generate transactional emails.
- Send group and event-related notifications.

**Interface Description:**

- Django sends emails through an SMTP server or external email API (service TBD).
- Uses Django's built-in email backend for sending messages securely.

#### Clubs & Societies Events API (AssureMemberships)

**Purpose:**  
Provide access to official DCU society and club event information.

**Functionality Required:**

- Retrieve upcoming events, society details, and relevant metadata.

**Interface Description:**

- Integration with the AssureMemberships REST API.
- Authenticated API requests fetch event and society data for in-app use.

#### Google Calendar API Interface

**Purpose:**  
Support availability matching and optional scheduling within groups.

**Functionality Required:**

- Allow users to link their Google Calendar.
- Read user-selected free/busy information.
- Optionally create group events with user approval.

**Interface Description:**

- Uses Google Calendar API via OAuth scopes granted during Google login.
- The system reads free/busy data or posts events depending on permissions granted.

#### Translation API for In-House Messaging

**Purpose:**  
Enable optional message translation inside the app's messaging feature.

**Functionality Required:**

- Translate user messages into selected languages.
- Support multilingual communication among group members.

**Interface Description:**

- Integrates with an external translation API (e.g., Google Cloud Translation).
- Django backend sends message text and receives translated output.
- Returned translations are displayed alongside original messages.

### Interfaces

#### Application User Interface (UI)

##### Interface Type

- The system provides a graphical user interface (GUI) which can be accessed with modern web browsers on web capable devices.
- Implemented as a Flutter Progressive Web App (PWA), it behaves like a native application with responsive layouts, offline capabilities, and installable application behaviour.

##### User Interaction Characteristics

- **Navigation:** Common navigation components such as tabs, drawers, and bottom navigation for accessing groups, events, and messaging.
- **Input Types:** Touch devices, mouse, keyboard for forms inputting, grouping, messaging, and scheduling.
- **Feedback:** Real-time form validation, loading indicators and components, notifications/snackbars for events, group invites, or errors.
- **Multilingual Support:** Translation for the in house group messaging and translation for the interface text in the Application using an external translation API such as Google's translation API.

##### Accessibility Requirements

- **Compliance:** Adheres to WCAG 2.1 guidelines to support users with impairments.
- **Keyboard Navigation:** All interactive elements are reachable via keyboard.
- **Screen Readers:** UI elements include labels compatible with assistive technologies for visually impaired users.
- **Contrast & Visibility:** Font colour and sizes must meet accessibility standards for contrast and readability for users with visual impairments.

##### Optimization Considerations

- **Responsiveness:** Interface adapts to different screen sizes and aspect ratios.
- **Performance:** Quick loading times, efficient data fetching and syncing over HTTPS, smooth animations with Material 3, and caching via PWA allowing for offline use.
- **Consistency:** Uniform designs across modules for predictable interaction, clear affordances for interactable UI elements.
- **Error Handling:** Clear and informative messaging guides users in the case of invalid input or failures.

##### Special Requirements

- Support for offline usage via PWA service workers.
- Touch-friendly and portrait compatible UI for mobile devices.
- Seamless Google account login via redirect for authentication.

#### Loop Plugin Interface

##### Purpose

Enable authenticated access from DCU Loop into the application and provide user/module information.

##### Interface Type

- Integration interface between the PWA and a custom plugin installed in the Loop LMS.
- Not a user-facing GUI, functions via API calls and token exchange.

##### Functionality Required

- Accept authenticated redirection from Loop into the Application.
- Provide basic user information (name, student ID).
- Optionally provide module enrolments for grouping related functionality.

##### Interface Description

- The plugin exposes a REST API or secure token on redirect.
- The PWA validates the token using Firebase authentication.
- The app may call plugin endpoints to fetch permitted user or course data.
- All communications occur over standard HTTPS protocols.

##### Optimization Considerations

- Minimal latency in token validation and data retrieval to provide seamless navigation from Loop to the app.
- Error handling for expired or invalid tokens with clear feedback to the user.

### Hardware Interfaces

Our System does not hardware-specific requirements. The Application is a Flutter PWA that runs on any device with a modern web browser. All communication is performed through network protocols that are standard on most devices, and no protocols need to be implemented that are specific to any one device.

### Software Interfaces

#### Loop (DCU Moodle Instance)

- **Name:** Moodle Learning Management System
- **Mnemonic:** Loop
- **Specification Number:** N/A
- **Version Number:** 4.x
- **Source:** Moodle HQ (open-source) / Dublin City University
- **Purpose:**  
    The system must integrate with the existing Loop platform to access course information, course assignments requiring grouping, and user roles/permissions.
- **Interface Definition:**  
    Communication is done through Moodle's Web Service API using REST over HTTPS.  
    Requests and responses are in JSON format. The Moodle plugin must authenticate using Moodle-provided tokens. Key endpoints include core_course_get_courses, user information retrieval (including user roles) e.g. core_enrol_users_courses, and group creation.

#### PostgreSQL

- **Name:** PostgreSQL
- **Mnemonic:** POSTGRES
- **Specification Number:** N/A
- **Version Number:** ^15.0
- **Source:** [https://www.postgresql.org](https://www.postgresql.org/)
- **Purpose:**  
    PostgreSQL is the relational database for storing data for DCU Groups System, including user information, course information, modules, groups, and for logging activity.
- **Interface Definition:**  
    The Server interacts with PostgreSQL via the Django ORM, which abstracts SQL queries into high-level model classes. Data is exchanged to and from the Server in standard SQL format over TCP/IP connections using the PostgreSQL protocol.

#### Django

- **Name:** Django Web Framework
- **Mnemonic:** DJANGO
- **Specification Number:** N/A
- **Version Number:** ^5.0.0
- **Source:** [https://www.djangoproject.com](https://www.djangoproject.com/)
- **Purpose:**  
    Django provides the backend REST API for the Application, handles grouping logic, user authentication, and interfaces with PostgreSQL and external systems like Loop (via the Plugin) and Google OAuth.
- **Interface Definition:**  
    Interfaces include REST API endpoints (JSON over HTTPS) called by the application. Django also connects to PostgreSQL using the database adapter (psycopg2) and to Firebase OAuth services via HTTPS requests.

#### Flutter

- **Name:** Flutter SDK
- **Mnemonic:** FLUTTER
- **Specification Number:** N/A
- **Version Number:** ^3.0.0
- **Source:** [https://flutter.dev](https://flutter.dev/)
- **Purpose:**  
    Flutter is used for developing the cross-platform mobile Application that students and lecturers use to interact with the System.
- **Interface Definition:**  
    Flutter communicates with the Django backend over REST APIs (HTTPS, JSON). It also interacts with Google OAuth for authentication, sending requests to obtain tokens and user information.

#### Firebase

- **Name:** Firebase Cloud Messaging / Firebase SDK
- **Mnemonic:** FIREBASE
- **Specification Number:** N/A
- **Version Number:** ^11.0.0
- **Source:** [https://firebase.google.com](https://firebase.google.com/)
- **Purpose:**  
    Firebase is used to send real-time push notifications to users via web APIs about group changes, assignments, or announcements.
- **Interface Definition:**  
    The Application communicates with Firebase via the Firebase SDK. Messages are exchanged using Firebase protocols (JSON payloads over HTTPS). Authentication uses Google service credentials managed by Firebase.

### Communications Interfaces

#### HTTPS (REST requests)

- **Purpose:** Secure communication between the components inside the System and to external components of the System, such as between the Application and Server and between the Server and the Plugin, and for authentication, between the Application and Firebase OAuth providers.
- **Protocol:** HTTPS (TLS 1.3+), TCP port 443.
- **Reference:** RFC 2818 (HTTP over TLS).
- **Notes:** All REST endpoints require authentication tokens (Firebase JWT or Plugin token).

#### WebSocket (Real-Time Messaging)

- **Purpose:** Provide low-latency updates for in-app group messaging, notifications, and real-time group information updates.
- **Protocol:** WebSocket over TLS (wss://), standard TCP port 443.
- **Reference:** RFC 6455 (WebSocket Protocol).
- **Notes:** Connections should be kept alive; handle reconnection if lost.

#### SMTP (Email Notifications)

- **Purpose:** Send emails (group invites, event notifications, confirmations).
- **Protocol:** SMTP over TLS, standard port 587 (submission) or 465 (SSL).
- **Reference:** RFC 5321 (SMTP).
- **Notes:** Emails sent by Django backend using configured SMTP provider; must handle authentication and retries.

### Memory Constraints

#### Application

The system has no specific memory constraints on clients' devices. As the Application is a PWA ,it runs in modern web browsers on many different devices. Memory usage is sandboxed and is managed by the browser and operating system.

#### Server

The Django server requires enough memory to handle the grouping algorithms and to do background tasks such as sending emails or fetching data from external APIs (Loop plugin, AssureMemberships, Google Calendar).

- Minimum recommended: 2GB RAM for small scale deployments.
- Production deployment may require more than 4GB RAM depending on the number of active users.

### Operations

#### Modes of Operation

##### Interactive Mode

- Students interact with the Application to form groups, join groups, collaborate on coursework, RSVP to events, and manage schedules.
- Lecturers or administrators may apply constraints to groups made for course assignments.

##### Automated/Background Mode

The Django server handles background tasks such as sending emails and interacting with the Database. It also serves as a bridge between the Application and the Plugin.

##### Periods of Interactive vs. Unattended Operation

**Interactive Operations:**

Typically during daytime hours when students access the app via browsers.

**Unattended Operations:**

- Nightly or periodic background tasks such as email dispatch, event updates from APIs, or database maintenance.
- Service worker updates and caching for the PWA may also occur without user interaction.

#### Data Processing Support Functions

Validation of users' input (group creation, messaging, event RSVPs).

Scheduling calculations for matching availability, grouping, or suggesting group formation times.

Translation of messages via the translation API.

Logging and monitoring usage statistics for system maintenance.

#### Backup and Recovery Operations

**Database Backups:**

Regular automated backups of user, group, and event data stored on the Database.

**Recovery Procedures:**

Ability to restore data in case of accidental deletion, system crash, or unexpected server failure.

#### Redundancy/Failover

Consideration for production deployment if high availability is required (e.g., cloud-based hosting with replication, Kubernetes).

### Site Adaptation Requirements

#### Initialization and Configuration Requirements

##### Django Backend Deployment

The Django backend must be deployed on the Google App Engine Flexible Environment using a Docker-based Python runtime.

##### Database Setup

A Google Cloud SQL PostgreSQL instance must be provisioned, migrated, and connected to App Engine through a secure private connection or SQL Proxy.

##### Flutter PWA Hosting

The Flutter PWA must be deployed through Firebase Hosting, with hosting configuration and deployment keys set up in advance.

##### Firebase Authentication

Firebase Authentication must be configured to permit login only through DCU Google Workspace accounts and provide OAuth credentials for the PWA.

##### Loop LMS Plugin

The Loop LMS plugin must be installed on the DCU Loop instance to enable secure handoff of authentication and module enrolment data.

##### External API Configuration

The Django backend must be configured with valid API keys and environment variables for required external services, including:

- Google Calendar API
- Translation API
- AssureMemberships Clubs & Societies API

##### SMTP Setup

SMTP credentials for sending automated email notifications must be added to the App Engine environment configuration.

##### Site-Specific Operational Considerations

- No physical or infrastructural modifications are required at DCU.
- The only institution-side change is installation and maintenance of the LMS plugin within DCU Loop.
- If DCU enforces scheduled downtime for Loop or associated services, synchronization tasks should be configured to avoid these windows.
- If DCU modifies authentication or API access policies, corresponding updates to App Engine and Firebase configuration may be required.

## Product / System Functions

Students at DCU often face difficulty when finding partners for coursework, projects, and campus activities. Loop, the university's learning management system, provides only limited lecture controlled grouping for coursework, leaving students without an effective, unified platform for discovering groups or matching with others based on their preferences. As a result, students rely heavily on informal methods such as Discord, WhatsApp, and in-lecture announcements. These have a varied success rate as they, depend on existing social circles, which can make it difficult for new or isolated students to find others. Lecturer-assigned random grouping partially addresses this but this method removes the students say in the grouping.

DCU Groups aims to fill this gap by providing a dedicated, campus-wide platform for forming groups and connecting students. It is an independent system but integrates with a Loop plugin for authentication and access to course enrolments. Outside of this interface, it functions as a standalone product, ensuring it can also serve non-academic groups, societies, and student-led initiatives.

Compared to existing solutions, the System centralises group discovery, reduces reliance on informal communication methods, and supports structured matching based on skills, interests, and availability. No equivalent university-wide tool currently exists at DCU, and similar systems at other universities demonstrate the value of centralised collaboration tools but are not directly applicable to DCU's infrastructure. This application therefore represents a tailored, self-contained solution designed to Application User Interface (UI)

## User Characteristics and Objectives

### Intended Users

#### Students

Undergraduate and postgraduate students enrolled in DCU.

#### Lecturers

Members of faculty responsible for creating assignments, managing student groups, and monitoring student progress.

### Educational Level

Students and lecturers will have at least secondary education, almost all students are university-level and familiar with the Universities LMS.

Lecturers are professionals with experience in academic administration.

### Technical Expertise

Users are somewhat comfortable with technology, familiar with Loop, and able to use mobile applications or websites.

Users may not have a good understanding of authentication protocols, backend systems, or database structures.

### Experience with Similar Systems

Students may have prior exposure to forming groups on Loop.

Students are likely to have a mobile device and to use mobile apps, while lecturers may primarily use desktops/laptops.

### Implications for Design

#### User Interface

The user interface must be intuitive, simple, and consistent across many devices (mobile and web, portrait, and landscape). Tooltips, error messages, and clear instructions are required.

#### Authentication

Google OAuth simplifies login to avoid technical complexity for students, as it is a familiar method of authentication.

#### Error Handling

System should handle common mistakes (e.g. incorrect group assignments, information sync failures) gracefully.

#### Performance

Students expect fast, responsive UI. Backend sync and heavy processing should run in the background to avoid disrupting the users' experience.

## Operational Scenarios

### Scenario 1 - Student Joins a Assignment Group

#### Actor

Student

#### Precondition

Student is logged into the Application and is enrolled in the assignment's module.

#### Steps

- Student launches the "Find Groups" for the specific module.
- The System shows available groups along with member slots and brief overview of members.
- The student chooses which group to join.
- System checks grouping constraints (e.g. group sizes) and verifies student's role.
- The student is added to the group by the System and the System updates the Database.
- System displays confirmation to the student and notifies other group members.

#### Postcondition

The Student has been successfully added to the group and group membership has been synchronized with Loop.

### Scenario 2 - Lecturer Creating Group Slots

#### Actor

Lecturer

#### Precondition

The lecturer must be logged in, assigned to the course, and must be authorized to oversee groups.

#### Steps

- The lecturer selects "Generate Group Slots for Assignment" in the app.
- The System prompts for group size, re-collaboration preferences, skill distribution, and other constraints.
- The Lecturer submits their choices.
- The Group assignments are automatically created by the System.
- Lecturer reviews groups and manually adjusts if necessary.
- Groups are approved by the lecturer.
- The System saves groups to the Database and syncs with Loop.

#### Postcondition

Groups are established, made visible to students, and synchronized with Loop.

### Scenario 3 - Student Using Group Chat

#### Actor

Student

#### Precondition

Student is logged in and belongs to at least one group.

#### Steps

- The Student opens the chat for a group.
- The System provides the chat message history from the Database.
- The Student writes and sends a message.
- The System safely saves the message in the Database and forwards the message to other members in the group.
- The Application shows timestamps for each message.
- If the server cannot be reached, the Application reattempts and informs the student of failure to deliver.

#### Postcondition

Messages are delivered securely to group members. Unauthorized users cannot access the group chat.

### Scenario 4 - A Student Viewing The Calendar for a Group

#### Actor

Student

#### Precondition

The Student has logged in and is a member of a group.

#### Steps

- The Student selects a group and opens the calendar tab.
- The System retrieves group calendar events from the Database.
- The Application displays deadlines, meetings, and events.
- The Student adds, edits, or deletes events if permitted.

#### Postcondition

Student can view and manage group calendar events that they have permissions for.

## Constraints

### Regulatory Policies

The System must comply with privacy regulations, including GDPR, as the System will handle identifying student and lecturer data.  
User authentication and data storage must follow DCU's IT policies.

### Hardware Limitations

The mobile application must support standard student devices, including Android and IOS smartphones with a minimum resolution of 720p.  
The Server must support concurrent access from students and lecturers without reduced performance.

### Interface to Other Applications

The system must integrate with Loop via the Moodle plugin API and use Firebase's Google OAuth Provider for authentication.  
External dependencies must be respected, for example, changes to Moodle API versions may impact functionality.

### Parallel Operation

Multiple users may interact with the system concurrently.  
Backend operations must support simultaneous requests and maintain data consistency.

### Audit Functions

Actions such as group creation, updates, and sync events must be logged for accountability.

### Control Functions

Lecturers must have administrative controls to create, modify, and delete groups and projects related to coursework.

### Higher-Order Language Requirements

The Server will be developed using Django.  
The Application will be built using Flutter.  
The Database will use PostgreSQL.

The Plugin will use PHP.

### Signal Handshake Protocols

All network communication must use HTTPS over TLS.

### Reliability Requirements

The system must provide consistent, accurate group assignments.  
No data should be lost during synchronization between Loop and the application.

### Criticality of the Application

Although not critical, accurate group allocation is essential for coursework management and deadlines.

### Safety and Security Considerations

User credentials and personal data must be encrypted in transit and at rest.  
OAuth tokens must be securely stored and automatically refreshed.  
The system must prevent unauthorized access and enforce role-based permissions.

## Assumptions and Dependencies

### Availability of Loop

It is assumed that Loop will remain operational, accessible, and compatible with the Moodle plugin used by the system. Any changes to Moodle API versions or availability may require updates to system requirements.

### Google OAuth Service Availability

The system depends on Firebase's Google OAuth Provider for authentication.

It is assumed that the provider remains stable and available. Changes to Google's Firebase, policy, or authentication flow would require changes to the login requirements.

### Stable Internet Connectivity

It is assumed that users (students and lecturers) have reliable internet access when using the Application. When offline operation will be limited to showing information cached by the PWA.

### Supported Mobile Platforms

The system assumes that devices used by students can run the application on a web browser that supports PWAs. Major OS or web standard changes may affect UI or performance requirements.

### Backend Server Availability

It is assumed that the Django backend server will have continuous uptime except during scheduled maintenance. Prolonged downtime would directly impact data syncing and group operations.

### PostgreSQL Database Availability

System requirements assume the PostgreSQL database remains available and properly maintained. Data storage, retrieval, and sync tasks rely on stable database operation.

### Institutional Policies and Data Protection Requirements

Requirements assume compliance with GDPR and university IT policies. Changes in data protection regulations or internal governance may require modification of security and data-handling requirements.

### User Access to Valid Institutional Accounts

It is assumed all users (students and lecturers) have active DCU email accounts compatible with Google OAuth. Loss of account access may affect login capabilities.

### Device Capability Assumptions

It is assumed that users' devices support HTTPS communication, push notifications and minimum performance requirements to run the application

### Third-Party Library and Framework Stability

The system relies on Django, Flutter SDK, PostgreSQL drivers, and Firebase libraries. Major breaking changes or deprecations in these technologies may influence system requirements.

## Apportioning of Requirements

### Integration with other systems that need grouping

Future support for other authentication systems beyond DCU group project grouping or integration with LMS other than Moodle.

### Customizable Group Assignment Algorithms

Support for advanced grouping strategies.

### UI/UX Enhancements

Custom themes, accessibility improvements, and personalization features can be introduced in later iterations.

# Specific Requirements

## External Interfaces

### Web Client Interface (Flutter PWA)

#### Name

Web Application Request/Response Interface

#### Purpose

Enables communication between the Flutter PWA and the Django Server.

#### Source/Destination

- **Source:** User's browser or installed PWA
- **Destination:** Django Server (App Engine Flexible)

#### Valid Range / Accuracy

- JSON payloads must match schema defined by the OpenAPI (Swagger) documentation for authentication, groups, events, and messaging.
- Maximum payload size follows browser and App Engine limits.

#### Units of Measure

- UTF-8 encoded text
- Boolean, integer, ISO8601 formatted datetime strings

#### Timing

- Real-time for standard CRUD operations
- Near-real-time for messaging and notifications over WebSockets

#### Relationships

- Depends on Firebase Authentication to supply identification tokens
- All requests validated by the Django backend

#### Screen/Window Organization

- Must support responsive web layout
- Forms submit JSON to Server's REST endpoints

#### Data Formats

- Request/response: JSON

#### Command Formats

- HTTPS requests using REST verbs (GET/POST/PUT/DELETE)

#### End Messages

- Success: HTTP 200/201 with JSON body
- Failure: HTTP 400/401/403/500 with JSON error codes

### Authentication Interface (Firebase Authentication + Google OAuth)

#### Name

OAuth Token Exchange Interface

#### Purpose

Provides secure authentication and identity verification.

#### Source/Destination

- **Source:** Google OAuth provider (using DCU issued Google accounts)
- **Destination:** Flutter PWA -> Firebase Auth -> Django Server

#### Valid Range

- ID tokens signed with Google public keys
- Tokens expire per OAuth policy

#### Units

- JWT tokens (base64)

#### Timing

- Token refresh handled by Firebase client SDK in background

#### Relationships

- Server verifies tokens before granting access

#### Data Formats

- OAuth JWT containing email, UID, expiry

### Loop LMS Plugin Interface

#### Name

Loop Plugin API Interface

#### Purpose

Transfers enrolment data, module details, and user identity from Loop to Django Server.

#### Source/Destination

- **Source:** DCU Moodle/Loop instance
- **Destination:** Django Server

#### Valid Range

- Student IDs, lecturer roles, module codes must match DCU Moodle schema

#### Units

- UTF-8 strings, numeric IDs

#### Timing

- Triggered on login, enrolment update, or scheduled sync

#### Relationships

- Must match the PostgreSQL schema on the backend
- Required for creating module-specific group workspaces

#### Data Formats

- JSON POST payloads from plugin
- Secured using a shared secret or Moodle web service token.

#### Name

Calendar Sync Interface

#### Purpose

Reads/creates event entries for group scheduling.

#### Source/Destination

- **Source:** Django Server
- **Destination:** Google Calendar API

#### Valid Range

- Compliant with Google Calendar event schema
- Datetimes must be ISO8601

#### Units

- UTC timestamps
- Text descriptions

#### Timing

- On availability updates, group scheduling actions e.g. meetings/events, or sync requests

#### Relationships

- May produce notifications the app must display

#### Data Formats

- REST JSON request/response

### Real-Time Messaging Interface (WebSockets)

#### Name

WebSocket Communication Channel

#### Purpose

Provides low-latency message delivery, group chat updates, and event notifications.

#### Source/Destination

- **Source:** Django WebSocket worker (e.g., Channels, Daphne, or ASGI server)
- **Destination:** Flutter PWA

#### Valid Range

- Messages limited in size based on server config
- User must be authenticated

#### Units

- UTF-8 JSON packets

#### Timing

- Real-time two way streaming
- Reconnect handled by client service worker

#### Relationships

- Writes to the PostgreSQL database
- Read alongside REST endpoints

#### Data Formats

- JSON envelope formats defined in the Server specification

### Email Notification Interface (SMTP)

#### Name

SMTP Dispatch Interface

#### Purpose

Sends automated email updates for group invitations, deadlines, or reminders.

#### Source/Destination

- **Source:** Django Server
- **Destination:** SMTP provider (DCU or external)

#### Valid Range

- Must include a valid sender domain
- Message size must meet SMTP limits

#### Units

- Plain text or HTML email bodies

#### Timing

- Background scheduled tasks or trigger-based send

#### Relationships

- Complements in-app notifications

#### Data Formats

- RFC-5322 compliant email format

### Database Interface (Cloud SQL PostgreSQL)

#### Name

PostgreSQL Data Storage Interface

#### Purpose

Stores persistent application data.

#### Source/Destination

- **Source:** Django ORM
- **Destination:** Cloud SQL PostgreSQL instance

#### Valid Range

- Follows schema constraints for groups, users, events, messages

#### Units

- SQL data types (UUID, varchar, integer, timestamptz, jsonb)

#### Timing

- On every CRUD operation

#### Relationships

- Backend logic depends on successful transactions
- Data is synchronized with Loop plugin inputs

#### Data Formats

- SQL queries generated by Django ORM

## Functional Requirements

### System Feature 1 - User Authentication

#### Introduction/Purpose

This feature authenticates users using Firebase Authentication's Google OAuth provider to ensure secure access to the system.

#### Stimulus/Response Sequence

**Stimulus:**

User clicks "Sign in with Google" in the application or user clicks the plugin on loop.

**Response:**

- The Flutter client invokes Firebase Authentication's Google sign in flow.
- If the user is not already logged into their Google account, Firebase prompts the user to authenticate through Google OAuth.
- Firebase completes the OAuth flow and returns a Firebase ID token to the Application.
- The Application sends this ID token to the Django Server.
- Django Server verifies the ID token.
- The Django Server verifies the token using Google public keys.
- System creates/updates user record.
- User is logged in.

#### Functional Requirements

**FR-1.1**  
The Application shall request authentication using Firebase Authentication with the Google OAuth 2 provider.

**FR-1.2**  
Firebase Authentication shall perform the Google OAuth login flow when required.

**FR-1.3**  
The Application shall obtain a Firebase ID token after successful authentication.

**FR-1.4**  
The Application shall include a valid Firebase ID token in all authenticated requests.

**FR-1.5**  
The Django Server shall verify Firebase ID tokens using Google public key infrastructure.

**FR-1.6**  
The system shall deny access when token verification fails.

**FR-1.7**  
The system shall create a new user record if no matching account exists.

**FR-1.8**  
The system shall accept only DCU-issued Google accounts.

**FR-1.9**  
The Application shall notify users when authentication fails.

**FR-1.10**  
Token refresh shall be handled by the Firebase SDK without user intervention.

### System Feature 2 - Moodle Course and Group Synchronization

#### Introduction/Purpose

This feature synchronizes user courses, activities, and group enrolment data between the Django Server and Moodle LMS instance via the Moodle Web Services API.

#### Stimulus/Response Sequence

**Stimulus:**

A lecturer selects "Sync Courses" in the Flutter app OR a scheduled sync is triggered.

**Response:**

- Django calls Moodle Web Services endpoint.
- Moodle returns course, activity, and enrolment data.
- Django Server stores or updates course records.
- Django Server returns updated course information to the Application.

#### Functional Requirements

**FR-2.1**  
The System shall request a list of courses associated with the authenticated user via the Moodle Web Services API.

**FR-2.2**  
The System shall retrieve group and activity information for each course.

**FR-2.3**  
The System shall validate the Moodle Web Services token before making any API calls.

**FR-2.4**  
The System shall store retrieved course, activity, and group data in the System's Database.

**FR-2.5**  
The System shall notify the user of any synchronization errors returned by Moodle.

**FR-2.6**

The System shall retry failed synchronization requests up to three times.

**FR-2.7**

The System shall log synchronization activity and errors

**FR-2.8**

The System shall only display modules that the user is enrolled in

**FR-2.9**  
The System shall only provide course, group, and activity information that the authenticated user is authorized to access based on their role.

### System Feature 3 - Group Creation & Management

#### Introduction/Purpose

Enables lecturers to auto-generate or manually configure student groups.

#### Stimulus/Response Sequence

**Stimulus:**

Lecturer selects "Generate Groups" and selects all constraints.

**Response:**

System computes grouping then displays editable groups, then saves groups locally and/or pushes to Loop.

#### Associated Functional Requirements

**FR-3.1**  
The System shall generate groups based on group size provided by the lecturer.

**FR-3.2**

The System shall generate groups based on whether a lecturer wants re-collaboration or not.

**FR-3.3**  
The System shall allow lecturers to manually adjust group composition before finalization.

**FR-3.4**  
The System shall validate group size constraints (minimum 2, maximum 20).

**FR-3.5**  
The System shall persist created group structures in the System's Database.

**FR-3.6**

The System shall ensure no student appears in more than one group per activity.

**FR-3.7**

The System shall prevent group creation if Loop sync is incomplete.

**FR-3.8**

The System shall allow exporting groups to Loop.

**FR-3.9**

The System shall ensure that group creation and operations for coursework are restricted to lecturer roles.

### System Feature 4 - Student View & Participation

#### Introduction/Purpose

Allows students to view group assignments and module data.

#### Stimulus/Response Sequence

**Stimulus:**

Student opens "My Groups"

**Response:**

System loads assigned groups and displays group members

#### Associated Functional Requirements

**FR-4.1**  
The System shall retrieve and display the student's assigned groups.

**FR-4.2**  
The System shall notify the student of changes to group assignments.

**FR-4.3**  
The System shall display course information synchronized from Loop.

**FR-4.4**

The System shall ensure that group information is refreshed and consistent after synchronization events.

**FR-4.5**

The System shall restrict students to viewing only groups to which they are assigned.

### System Feature 5 - Shared Group Calendar

#### Introduction/Purpose

Allows students view group deadlines, meetings, and other calendar events, and to modify shared calendar entries if permitted.

#### Stimulus/Response Sequence

**Stimulus**:

Student selects the group to view its calendar.

**Response:**

System loads group's assigned calendar and displays all events and deadlines. Students can add or remove events if they have permission.

#### Associated Functional Requirements

**FR-5.1**  
The System shall retrieve and display the selected groups calendar.

**FR-5.2**  
The System shall allow the user to add and delete from the selected group's calendar.

**FR-5.3**  
The System shall display all deadlines and scheduled events associated with the group.

### System Feature 6 - Group Discussion Feature

#### Introduction/Purpose

Allows students to chat amongst their assigned groups via a chat interface.

#### Stimulus/Response Sequence

**Stimulus:**

Student selects the group to view its chat.

**Response:**

System loads assigned chat panel for that group and displays previous messages, allowing real-time messaging.

#### Associated Functional Requirements

**FR-6.1**  
The System shall retrieve and display all messages for the selected group.

**FR-6.2**  
The System shall allow the user to send new messages.

**FR-6.3**

The System shall store messages in encrypted format securely in the database.  
**FR-6.4**

The System shall prevent users from accessing messages of groups they do not belong to.  
**FR-6.5**

The System shall display timestamps for each message.  
**FR-6.6**

The System shall handle message delivery failures gracefully, including retry or user notification.

## Performance Requirements

### Static Capacity Requirements

| Requirement ID | Description | Value |
| --- | --- | --- |
| PR-1.1 | Max simultaneous authenticated users supported | 2,500 |
| PR-1.2 | Peak concurrent users supported | 2,500 |
| PR-1.3 | Maximum user records stored in Database | 20,000 |
| PR-1.4 | Maximum modules synchronized from Loop | 5,000 |
| PR-1.5 | Maximum group memberships per academic year | 50,000 |
| PR-1.6 | Maximum chat messages stored per semester | 200,000 |
| PR-1.7 | Maximum calendar events stored per group | 500 |
| PR-1.8 | Supported client devices | Any modern device capable of running a PWA |

### Dynamic Performance Requirements

| Requirement ID | Operation | Performance Target |
| --- | --- | --- |
| PR-2.1 | Authentication token validation | Less than 500ms for 95% of attempts |
| PR-2.2 | Module synchronization | Less than 2s for users with under 10 modules |
| PR-2.3 | Group list loading | Less than 500ms for 95% of requests |
| PR-2.4 | Chat message send latency | Less than 350ms |
| PR-2.5 | Loading last 50 chat messages | Less than 350ms |
| PR-2.6 | Calendar event loading | Less than 950ms |

### Server and Database Performance

| Requirement ID | Operation | Performance Target |
| --- | --- | --- |
| PR-3.1 | API throughput | Greater than 200rq/s during peak |
| PR-3.2 | Database read queries | Less than 50ms for 95% of operations |
| PR-3.3 | Daily automated backups | Complete in less than 15 minutes with no degradation obvious to the user |

### Availability Requirements

| Requirement ID | Category | Value |
| --- | --- | --- |
| PR-4.1 | System uptime | 99.5% over 30 day period |
| PR-4.2 | Recovery Time Objective (RTO) | Less than 10 minutes |
| PR-4.3 | Recovery Point Objective (RPO) | Less than 5 minutes of data loss |

## Logical database requirements

### Data Entities and descriptions

<div class="joplin-table-wrapper"><table><tbody>
<tr><th colspan="2"><p>User</p></th></tr>
<tr><td><p>Attribute</p></td><td><p>Description</p></td></tr>
<tr><td><p>UserID (PK)</p></td><td><p>Unique identifier for each user.</p></td></tr>
<tr><td><p>GoogleID</p></td><td><p>Unique Google OAuth identifier.</p></td></tr>
<tr><td><p>Email</p></td><td><p>DCU provided email address. (Encrypted)</p></td></tr>
<tr><td><p>FirstName</p></td><td><p>First name from Google profile. (Encrypted)</p></td></tr>
<tr><td><p>LastName</p></td><td><p>Last name from Google profile. (Encrypted)</p></td></tr>
<tr><td><p>UserRole</p></td><td><p>Student or Lecturer.</p></td></tr>
<tr><td><p>LastLogin</p></td><td><p>Timestamp of last successful login.</p></td></tr>
</tbody></table></div>

<div class="joplin-table-wrapper"><table><tbody>
<tr><th colspan="2"><p>Enrolment</p></th></tr>
<tr><td><p>Attribute</p></td><td><p>Description</p></td></tr>
<tr><td><p>EnrolmentID (PK)</p></td><td><p>Unique record identifier.</p></td></tr>
<tr><td><p>UserID (FK)</p></td><td><p>Student enrolled.</p></td></tr>
<tr><td><p>CourseID (FK)</p></td><td><p>Course enrolled in.</p></td></tr>
<tr><td><p>EnrolmentRole</p></td><td><p>"Student," "Lecturer," or "Non-editing Teacher."</p></td></tr>
</tbody></table></div>

<div class="joplin-table-wrapper"><table><tbody>
<tr><th colspan="2"><p>Activity</p></th></tr>
<tr><td><p>Attribute</p></td><td><p>Description</p></td></tr>
<tr><td><p>ActivityID (PK)</p></td><td><p>Unique identifier.</p></td></tr>
<tr><td><p>CourseID (FK)</p></td><td><p>Course the activity belongs to.</p></td></tr>
<tr><td><p>Name</p></td><td><p>Name of activity (e.g., "Group Project 1").</p></td></tr>
<tr><td><p>Type</p></td><td><p>Activity type (assignment, discussion, project).</p></td></tr>
<tr><td><p>MoodleActivityID</p></td><td><p>Reference to Moodle activity.</p></td></tr>
</tbody></table></div>

<div class="joplin-table-wrapper"><table><tbody>
<tr><th colspan="2"><p>Group</p></th></tr>
<tr><td><p>Attribute</p></td><td><p>Description</p></td></tr>
<tr><td><p>GroupID (PK)</p></td><td><p>Unique group identifier.</p></td></tr>
<tr><td><p>ActivityID (FK)</p></td><td><p>The activity the group belongs to.</p></td></tr>
<tr><td><p>GroupName</p></td><td><p>System-generated or lecturer-defined.</p></td></tr>
<tr><td><p>CreatedBy (FK)</p></td><td><p>UserID of the lecturer who created it.</p></td></tr>
<tr><td><p>CreatedAt</p></td><td><p>Timestamp.</p></td></tr>
<tr><td colspan="2"><p>Constraints:</p></td></tr>
<tr><td colspan="2"><ul><li>A student may not belong to more than <em>one</em> group per activity.</li></ul></td></tr>
</tbody></table></div>

<div class="joplin-table-wrapper"><table><tbody>
<tr><th colspan="2"><p>GroupMembership</p></th></tr>
<tr><td><p>Attribute</p></td><td><p>Description</p></td></tr>
<tr><td><p>GroupMembershipID (PK)</p></td><td><p>Unique identifier.</p></td></tr>
<tr><td><p>GroupID (FK)</p></td><td><p>Group the student belongs to.</p></td></tr>
<tr><td><p>UserID (FK)</p></td><td><p>Student assigned to the group.</p></td></tr>
</tbody></table></div>

<div class="joplin-table-wrapper"><table><tbody>
<tr><th colspan="2"><p>CalendarEvent</p></th></tr>
<tr><td><p>Attribute</p></td><td><p>Description</p></td></tr>
<tr><td><p>EventID (PK)</p></td><td><p>Unique identifier.</p></td></tr>
<tr><td><p>GroupID (FK)</p></td><td><p>Group the event belongs to.</p></td></tr>
<tr><td><p>Title</p></td><td><p>Event name (e.g., "Meeting").</p></td></tr>
<tr><td><p>Description</p></td><td><p>Optional details.</p></td></tr>
<tr><td><p>DueDate</p></td><td><p>Deadline or event date/time.</p></td></tr>
<tr><td><p>CreatedBy (FK)</p></td><td><p>User who created the event.</p></td></tr>
<tr><td><p>CreatedAt</p></td><td><p>Timestamp.</p></td></tr>
</tbody></table></div>

<div class="joplin-table-wrapper"><table><tbody>
<tr><th colspan="2"><p>ChatMessage</p></th></tr>
<tr><td><p>Attribute</p></td><td><p>Description</p></td></tr>
<tr><td><p>MessageID (PK)</p></td><td><p>Unique identifier.</p></td></tr>
<tr><td><p>GroupID (FK)</p></td><td><p>Chat group.</p></td></tr>
<tr><td><p>UserID (FK)</p></td><td><p>Sender.</p></td></tr>
<tr><td><p>MessageText</p></td><td><p>Content of the message.</p></td></tr>
<tr><td><p>Timestamp</p></td><td><p>When message was sent.</p></td></tr>
</tbody></table></div>


![Class Diagram](https://gitlab.computing.dcu.ie/mcgoldr6/2026-csc1049-dcugroupfinder/-/raw/main/functional_spec/images/class_diagram.png)
### Data Relationships

A high-level summary of key relationships:

- **(User) 1 - N (Enrolment) - N (Course)**
- **(Course) 1 - N (Activity)**
- **(Activity) 1 - N (Group)**
- **(Group) 1 - N (GroupMembership) - N (User)**
- **(Group) 1 - N (CalendarEvent)**
- **(Group) 1 - N (ChatMessage)**

### Access Requirements

<div class="joplin-table-wrapper"><table><tbody>
<tr><th colspan="3"><p>User (Student & Lecturer)</p></th></tr>
<tr><td><p>Entity</p></td><td><p><strong>Read</strong></p></td><td><p><strong>Write</strong></p></td></tr>
<tr><td><p>User</p></td><td><p>Own profile</p></td><td><p>No direct writes (handled via OAuth)</p></td></tr>
<tr><td><p>Course</p></td><td><p>Yes (enrolled only)</p></td><td><p>Lecturers only</p></td></tr>
<tr><td><p>Group</p></td><td><p>Yes (own group only)</p></td><td><p>Lecturers only (creation)</p></td></tr>
<tr><td><p>GroupMembership</p></td><td><p>Own only</p></td><td><p>Lecturers only</p></td></tr>
<tr><td><p>CalendarEvent</p></td><td><p>Group events</p></td><td><p>Group members (add/delete)</p></td></tr>
<tr><td><p>ChatMessage</p></td><td><p>Group chat</p></td><td><p>Group members</p></td></tr>
</tbody></table></div>


### Integrity Constraints

#### User Email Constraint

- Emails must match institution domain (e.g., @mail.dcu.ie/@dcu.ie).

#### Referential Integrity

- Foreign keys (e.g., CourseID, UserID) must reference existing entities.

#### Group Membership Constraint

- A student cannot appear in more than one group per activity.

#### Calendar Event Constraints

- Event dates must be valid ISO 8601 timestamps.

#### Chat Message Constraints

- Messages must be associated with a valid user and group.

#### Synchronization Integrity

- MoodleCourseID and MoodleActivityID must match valid Moodle records.

#### Uniqueness Constraints

- GoogleID, Email must be unique per user.
- Activity names unique for each course.

### Data Retention Requirements

#### User Data

- Retained for duration of system use unless account deletion is requested.

#### Course & Enrolment Data

- Retained for at least one academic year after course completion.

#### Group & Activity Data

- Retained until academic year rollover unless lecturer archives it.

#### Calendar Events

- Retained until course completion + 6 months.

#### Chat Messages

- Stored for the duration of the module unless university policy dictates deletion.

#### Moodle Synchronization Records

- Sync logs retained for 30-90 days for debugging/auditing.

### Data Volume and Frequency of Use

#### Authentication Data

- Accessed frequently (every login).

#### Course and Activity Data

- Synced manually or on schedule (daily or weekly).

#### Group Data

- Created infrequently (per project).

#### Calendar Data

- Accessed frequently; updated occasionally.

#### Chat Data

- High read/write frequency during peak group activity.

## Design Constraints

### Standards Compliance

#### Authentication Standards

- OAuth 2.0 (RFC 6749) and OpenID Connect specifications must be followed for user authentication.
- The System shall adhere to Google's security requirements for handling tokens, validating tokens, and redirecting URIs.

#### Data Protection & Privacy

- The System must adhere to the General Data Protection Regulation (GDPR), including:
  - Lawful processing of personal data (information for student and lecturer).
  - Secure handling of identifying information (email, Google ID).
  - Right to access, rectification, and deletion of data on request.
  - Minimizing stored personal information.

#### Institutional IT Policies

- Access must be limited to DCU Google accounts (e.g., @dcu.ie).
- Integration must comply with DCU Loop/Moodle API usage policies, including rate limits, access control, and token management.

#### Report & Data Format Standards

- Course, group, and calendar data that is exchanged with Moodle must follow the Moodle Web Services API format, including JSON structures and variable naming conventions.
- Audit log entries (e.g. synchronisation logs, group changes) must follow a consistent, timestamped logging format.

#### Data Naming Standards

- All database table names, attributes, and identifiers shall follow snake_case in the case of the python Django Server and lowerCamelCase for the Flutter PWA.
- Moodle references (CourseID, ActivityID) shall adhere to the official Moodle naming convention.

#### Audit and Traceability Requirements

The System must implement basic audit tracing to ensure accountability and track system activity:

- Authentication logs:  
    Record login attempts, OAuth failures, and errors related to token validation.
- Moodle synchronization logs:  
    Record successful synchronisation, failed synchronisation, and data conflict summaries.
- Group change logs:  
    Capture lecturer actions such as:
  - Group creation
  - Group deletion
  - Change of group composition
- Error logs:  
    For API failures, database integrity violations, and invalid user actions.

These logs must include:

- Timestamps
- User actions
- Affected Entities
- Before/after values where applicable (e.g. group membership edits)

## Software System Attributes

### Reliability

#### System Uptime

- The Server shall maintain an uptime of at least 99.5% over a 30 days, excluding scheduled maintenance.

#### Error Handling

- The System shall handle sudden failures (e.g. network failures, API downtime) without crashing the whole system.

#### Data Integrity

- Data (user profiles, group assignments, calendar events, or chat messages) shall not be lost during regular operation or during recovery of the System from a state of failure.

#### Automated recovery

- In the event of a failure of the Server, the system shall automatically restart and continue regular operations.

#### Mean Time Between Failures (MTBF)

- The Server shall have an MTBF of at least 3000 hours.

#### Fault tolerance

- Partial service outages (e.g. Loop downtime) shall not affect unrelated features, the system shall log the failure and notify the user appropriately.

### Availability

#### Operational availability

The system shall be available 24/7 for all authenticated users, except for the scheduled maintenance periods.

#### Scheduled maintenance

Maintenance windows shall be announced at least 48 hours in advance and shall be limited to a maximum of 2 hours per week.

#### System recovery

- The system shall allow users to resume their work after a failure with minimal data loss.
- For form submissions or chat messages in transit, resuming from the last unsaved action is allowed.
- Calendar updates or group modifications shall be logged and recovered automatically in the event of a the Server crashing.

#### Checkpointing

Critical operations such as grouping, Loop synchronization, and calendar updates shall implement checkpoints to allow recovery without repeating the whole process.

#### Redundancy

Server processes critical for authentication, course syncing, and data storage shall have failover to ensure uninterrupted service.

### Security

The system must ensure protection against accidental or malicious access, modification, destruction, or disclosure of user and system data. Security measures will include both technical controls and compliance with GDPR. The specific security requirements are as follows:

#### Authentication and Authorization

- Only DCU Google accounts may log in via Firebase Authentication.
- Role-based access controls (RBAC) will restrict functionality:
  - Students: create/join groups, RSVP to events, send messages.
  - Lecturers/Administrators: assign group constraints, moderate course related content.

#### Data Protection and Privacy

- Personal information, including but not limited to: names, email addresses, and course enrolments, must be encrypted in transit (HTTPS/TLS) and at rest (AES-256 encryption in the Database).
- Sensitive information, such as OAuth tokens, must be stored securely and tokens must be automatically refreshed.
- System design must ensure adhere to GDPR, allowing for the ability to delete personal information or to make personal data anonymous on user's request.

#### Cryptographic Measures

- All communications between the PWA, Django Server, Firebase services, and external APIs must use TLS.
- Passwords or tokens must not be stored in plain text, instead secure hashing and tokenization must be used.

#### Logging and Monitoring

- Logs of group creation, updates, message sending, and API interactions must be maintained to detect anomalies or unauthorized activity.
- Logs must avoid storing sensitive personal data and must comply with GDPR.

#### Module and Communication Restrictions

- The Application and Django Server communicate over secure REST APIs so that the Application does not have direct access to the Database.
- External API (Loop, Google Calendar, AssureMemberships) access is restricted via API keys and scopes, minimizing exposure.

#### Data Integrity

- Critical variables of the System, such as group memberships, event RSVPs, and grouping calculations, must include validation and safeguards against accidental or malicious interference.
- Transactions in the PostgreSQL database must be ACID-compliant to maintain consistency.

### Maintainability

#### Modular Design

- The System is made up of several separate modules. These are: Application, Server, Database, and the Plugin.
- To enable modifications that do not affect other modules, each module has defined interfaces (REST APIs, database schema, Firebase hooks).

#### Code Readability and Documentation

- All code must have comments explaining the code and the code must follow consistent naming conventions.
- Each module's documentation, including architecture diagrams, API endpoints, and database schema descriptions, must be maintained.

#### Configurability and Environment Management

- Environment settings (API keys, database connections, OAuth credentials) are saved in separate configuration files or environment variables to make updates simpler.
- Standard platforms such as Google App Engine, Firebase Hosting, Google Cloud SQL, are used for deployment, and environment configuration is documented.

#### Testability

- When feasible, automated test suites shall be used in each module to facilitate integration and unit testing.
- Critical business logic (group formation, event scheduling, authentication) must be covered in tests.

#### Ease of Updates and Extensions

- New features, such new notifications or integrations, should only require changes to a single module rather than altering the system as a whole.
- To prevent modules from breaking, Database schema modifications must be versioned and documented.

#### Error Handling and Logging

- Clear error messages and logging ease troubleshooting and maintenance.
- Logs must distinguish between system errors and user errors to make debugging easier.

### Portability

#### Host-Independent Design

- **Use of Portable Languages:**  
    The System is mostly implemented in Python (Server), Dart (Application), and PHP (Plugin).
- **Minimal Code Dependent on Host:**  
    File paths and OS dependent code make up less than 5% of the System's codebase.

**Rationale:** Code that is less host-dependent is easier to maintain and may be deployed on a variety of operating systems (Linux, Windows, Android/iOS).

**Measurement and Testing:**

- Verify complete equivalent functionality by deploying the Server on a minimum of two different Linux distributions, such as Ubuntu and Debian.
- Deploy PWA Application on Firebase and access from multiple devices and verify core features (login, group sync, calendar, chat) work regardless of device.

#### Language Subsets and Compilers

- **Cross-platform compatibility is ensured by using portable libraries**:
  - Python: Only standard libraries and proven third-party packages.
  - Dart: Only Flutter-native APIs, avoiding plugins that only work on certain devices.

**Rationale:** Limiting to portable libraries and APIs lessens reliance on OS specific features and simplifies upcoming migrations.

**Measurement and Testing:**

- Make sure there are no OS specific libraries or APIs by using static code analysis tools.
- Unit tests pass on both development and production environments.

#### Operating System and Platform Considerations

- **Server:** Made for Linux servers but portable to Windows or macOS for development/testing.
- **Application:** Flutter PWA deployable through Firebase.

**Rationale:** Supporting multiple OS ensures that students and lecturers can access the system from their devices.

**Testing/Measurement:**

- Confirm backend deploys on at least two OS.
- Confirm frontend works across multiple devices with different form factors.

### Summary

The system achieves high portability through:

- Using proven, portable languages (Python/Dart/PHP) and multiplatform frameworks (Django/Flutter).
- Minimizing code that depends on the host and using OS-agnostic APIs.
- Testing across multiple platforms to ensure consistent behaviour.
- Structuring code with maintainability and easy deployment in mind.

Portability ensures that the system can adapt to requirement changes with effort required.

# System Architecture

The System uses a distributed, modular architecture that clearly separates server-side computation, client-facing features, and dependence on other services. As a Flutter PWA, the Application offers a cross platform compatible UI. The Django framework is used to construct the Server, which manages data and handles core business logic. To handle authentication, data services, and interoperability requirements, the overall design integrates external services, such as Firebase, Google OAuth, and DCU's Loop LMS.

## Architectural Overview

### Application (Flutter PWA)

- Offers the UI for users. Handles user inputs, shows group and module data, and uses REST APIs and WebSockets to communicate with the Server. The Application uses PWA features to enable caching, allowing limited offline usage.

### Server (Django Server on App Engine Flexible Environment)

- Handles business logic and authentication. The Server enforces role-based access, and controls CRUD operations for Database. Communicates with external services and exposes REST endpoints that the Application can use.

### Database (Cloud SQL PostgreSQL)

- Holds information about users, courses, activities, groups, calendar events, and chat messages. Guarantee referential integrity and role-based access enforcement.

### Authentication (Firebase Authentication with Google OAuth)

- Manages session logic and user login. Guarantees that only DCU accounts can access the system.

### Third-Party Integration

#### Loop LMS Plugin

- Provides course and group enrolment data to the backend.

#### Google Calendar API

- Enables creation and retrieval of group-related events.

#### SMTP Provider

- Sends automated email notifications for group updates, deadlines, and events.

## Component Interaction

- Users can use installed PWA or a web browser to access the application.
- The Application uses WebSockets for live updates and REST APIs for common operations to communicate with the Server.
- The Application acquires a Firebase Authentication ID token, which it adds to all requests to the Server.
- The Server validates the Firebase Authentication ID token using Firebase's verification libraries before allowing access.
- The Server synchronizes course and group data with the Loop LMS via the plugin.
- Calendar events are created and updated through the Google Calendar API.

## External or Reused Components

- Flutter SDK (Application)
- Django web framework (Server)
- Firebase Authentication (user authentication and token management)
- Google Calendar API
- Loop LMS Plugin (course and enrolment data)
- PostgreSQL (managed via Cloud SQL)

## Design Considerations

- Separation of responsibilities ensures modularity: Application handles UI, Server handles logic and Database.
- External services handle authentication, reducing the need for custom implementation.
- Architecture supports horizontal scaling through App Engine Flexible and managed database instances.
- Security measures, including HTTPS, OAuth tokens, and database access controls, protect sensitive student data.

# High-Level Design

## Architectural Overview

The System follows a modular, distributed architecture composed of four main layers:

- **Application (PWA):**  
    A Flutter-based client running in a browser or as an installed PWA. It manages the UI, handles local state, and communicates with the Server using REST and WebSockets.
- **Server (Django):**  
    Hosts business logic, request validation, and access control. It handles all interactions with the Database and external services, including verification of Firebase ID tokens and integration with the Loop LMS plugin.
- **Database:**  
    Maintains persistent storage for users, groups, events, and related domain objects.
- **External Services:**  
    Third-party services integrated with the system, including Firebase Authentication, Google Calendar API, SMTP email service, and the DCU Loop LMS instance.

![Architectural Diagram](https://gitlab.computing.dcu.ie/mcgoldr6/2026-csc1049-dcugroupfinder/-/raw/main/functional_spec/images/sys_arch_diagram.png)
## Component Responsibilities

### Application

- Performs client-side authentication using Firebase.
- Sends ID tokens to the Server for verification.
- Presents course, group, and calendar information.
- Sends CRUD operations to the Server.
- Receives updates from WebSockets.

### Server

- Validates Firebase ID tokens.
- Exposes REST endpoints.
- Synchronizes course, activity, and group data with the Loop LMS plugin.
- Integrates with Google Calendar.
- Sends notifications via SMTP.
- Enforces permissions and role restrictions.

### Database

- Stores all persistent entities.
- Ensures consistency and indexing for efficient querying.

### External Services

- **Firebase Authentication:** Issues and validates ID tokens.
- **Loop LMS Plugin:** Provides course and enrolment data.
- **Google Calendar API:** Manages event synchronization.
- **SMTP Service:** Sends emails.

## Data Flow Model

![Data flow model](https://gitlab.computing.dcu.ie/mcgoldr6/2026-csc1049-dcugroupfinder/-/raw/main/functional_spec/images/data_flow_diagram.png)
## Interaction Model

![Sequence diagram](https://gitlab.computing.dcu.ie/mcgoldr6/2026-csc1049-dcugroupfinder/-/raw/main/functional_spec/images/sequence_diagram.png)
## Deployment Model

![Deployment model](https://gitlab.computing.dcu.ie/mcgoldr6/2026-csc1049-dcugroupfinder/-/raw/main/functional_spec/images/deployment_diagram.png)
# Preliminary Schedule

This schedule lists the main tasks, who is doing them, and when they happen.

### Tasks and Dependencies

| Task ID | Task Name | What It Involves | Depends On | Who Does It |
| --- | --- | --- | --- | --- |
| T1  | Requirements Finalization | Finalize what the System does & how it works | None | Both |
| T2  | Design Plan | Create diagrams and overall plan for the system | T1  | Both |
| T3  | Plugin Development | Make the Plugin | T2  | Developer A |
| T4  | Server Development | Make the Server | T2  | Developer A |
| T5  | App Development | Make the user-facing Application | T2  | Developer B |
| T6  | External Service Setup | Add features that utilise external APIs | T4  | Developer B |
| T7  | Database Setup | Design the Database and organize data | T4  | Developer B |
| T8  | System Integration | Combine parts of System | T3, T4, T5, T6, T7 | Both |
| T9  | Testing | Check everything works | T8  | Both |
| T10 | Deployment | Make the app available to users | T9  | Both |

### Timeline

| Task ID | Start | End | Notes |
| --- | --- | --- | --- |
| T1  | 17 Nov 2025 | 28 Nov 2025 | Plan and finalize requirements |
| T2  | 24 Nov 2025 | 28 Nov 2025 | Create System diagrams and plan |
| T3  | 8 Dec 2025 | 5 Jan 2026 | Work on Plugin (holiday period included) |
| T4  | 8 Dec 2025 | 2 Jan 2026 | Build Server logic and APIs |
| T5  | 8 Dec 2025 | 23 Jan 2026 | Build Application screens and logic |
| T6  | 5 Jan 2026 | 23 Jan 2026 | Connect to external services |
| T7  | 2 Jan 2026 | 16 Jan 2026 | Set up database for the system |
| T8  | 24 Jan 2026 | 29 Jan 2026 | Combine all parts of the system |
| T9  | 29 Jan 2026 | 12 Feb 2026 | Test everything |
| T10 | 12 Feb 2026 | 18 Feb 2026 | Make the system live for users |

### Resources

**Hardware**  
Computers for developers, cloud server, app hosting, and database service (Google products).

**Software**  
Flutter, Django, Firebase, Google Cloud tools, database software, version control, and testing tools.

**Work Distribution**

Developer A (Jack Mc Mahon): Server, Plugin

Developer B (Ryan Mc Goldrick): Application, Database

Both: Planning, testing, and deployment

### Gantt Chart of Timeline of Project

![Gantt Chart](https://gitlab.computing.dcu.ie/mcgoldr6/2026-csc1049-dcugroupfinder/-/raw/main/functional_spec/images/gantt_diagram.png)
# Appendices

## Issues

### Grouping Complexity

Grouping is challenging because the number of possible groupings grows super-exponentially as the number of elements increases. Each element can have preferences, and there may be constraints on group makeup. Finding a grouping that satisfies all preferences as best as possible is a computationally hard (NP-Hard), making finding the perfect groupings infeasible for user facing apps.

#### Possible Solutions

- **Hedonic Game with Nash Stability**
  - Each player has preferences over which group it belongs to.
  - A grouping is Nash stable if no individual would be happier in another group.
  - A greedy algorithm iteratively adjusts groups to improve individual satisfaction until no one wants to move, producing a locally stable solution**.**
- **Hedonic Game with Core Stability**
  - This approach considers groups as coalitions and seeks a core stable configuration, where no subset of players can leave their current groups and form a new group to make themselves all better off.
  - A greedy heuristic builds groups iteratively while checking constraints and preferences to approximate a core stable outcome.

Both solutions are greedy heuristics that approximate a best fit for groups. This significantly reduces the computation complexity of grouping with the trade-off that there may be a better grouping than what is found.

Still it may be the case for certain grouping configurations that neither solution meets non functional requirements for the time it takes to group. To get around this, it is likely that we will need to implement multi threading in python. Due to the global interpreter lock preventing true multi threading on regular python versions, a free-threaded version of python 3.14 may be required.