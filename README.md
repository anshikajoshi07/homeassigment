# Flodo AI Take-Home Assignment: Task Management App

## Overview
This Flutter app implements a functional Task Management system as per the Flodo AI assignment requirements. It follows **Track B: Mobile Specialist** - a polished mobile app with local persistence using SharedPreferences, no backend required.

## Features Implemented

### Core Requirements ✅
- **Task Data Model**: Exact four fields - Title, Description, Due Date, Status (To-Do/In Progress/Done), Blocked By (optional link to another task)
- **Main List View**: Displays all tasks, sorted by due date. Blocked tasks are visually greyed out until their blocker is marked "Done"
- **Task Creation/Edit Screen**: Form to input all required fields with validation
- **CRUD Operations**: Create, Read, Update, Delete tasks
- **Drafts**: User input persists across app minimize/back when creating new tasks
- **Search & Filter**: Text search by title, dropdown filter by status
- **Technical Requirements**: 2-second async delay on create/update with non-freezing UI, loading spinner, and disabled save button

### Technical Implementation
- **Framework**: Flutter & Dart
- **Persistence**: SharedPreferences for local storage
- **State Management**: Stateful widgets with setState
- **UI/UX**: Material 3 design, responsive layout, clear loading states
- **Validation**: Form validation for required fields

## Project Structure
```
lib/
  main.dart          # Complete app implementation
pubspec.yaml         # Dependencies (shared_preferences)
```

## How to Run
1. Ensure Flutter is installed
2. Navigate to project directory: `cd homeassigment/task`
3. Install dependencies: `flutter pub get`
4. Run the app: `flutter run`

## AI Usage in Development
This app was built using GitHub Copilot with the following key prompts:

### Main Implementation Prompt
"Build a Flutter Task Management app with the following requirements:
- Task model: title, description, dueDate, status (To-Do/In Progress/Done), blockedById
- Main screen: list view with search by title and status filter
- Blocked tasks visually distinct (greyed) until blocker is Done
- Create/Edit form with drafts persistence
- 2-second delay on save with loading state
- Local persistence with SharedPreferences"

### Key Code Generation
- Task model and JSON serialization
- Stateful list page with filtering and sorting
- Form page with validation and draft saving
- Async save with delay and UI feedback

### AI Hallucinations Fixed
None encountered - Copilot provided accurate, idiomatic Flutter code. One minor adjustment was needed for deprecated DropdownButtonFormField `value` parameter, updated to `initialValue` as per analyzer warnings.

## Stretch Goals (Optional)
Not implemented, but could be added:
- Debounced autocomplete search with match highlighting
- Recurring tasks with automatic duplication
- Drag-and-drop task reordering with persistent order

## Notes
- App uses Material 3 theme with indigo color scheme
- Tasks are sorted by due date in the list
- Blocked status is computed dynamically based on blocker task status
- Drafts are cleared after successful task creation
