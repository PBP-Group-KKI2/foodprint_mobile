# FoodPrint Mobile

[![Flutter checks](https://github.com/PBP-Group-KKI2/foodprint_mobile/actions/workflows/flutter.yml/badge.svg)](https://github.com/PBP-Group-KKI2/foodprint_mobile/actions/workflows/flutter.yml)

**FoodPrint** is a food waste reporting and data platform. Citizens report the food waste they find around them. Officials claim and clear those reports. Organizations and local governments use the collected data to plan their actions. The app also teaches people how to sort and reduce food waste.

This repository holds the Flutter mobile app. It talks to the existing FoodPrint Django website through a REST API built with Django REST Framework (DRF).

- Website: https://delitha-theodora-foodprint.pws.cs.ui.ac.id
- API documentation (Swagger): https://delitha-theodora-foodprint.pws.cs.ui.ac.id/api/docs/ (ReDoc: `/api/redoc/`)
- Django repository: https://github.com/PBP-Group-KKI2/foodprint
- APK download: https://github.com/PBP-Group-KKI2/foodprint_mobile/releases/latest
- Promo video: https://youtu.be/d8jN6w01Kb0

---

## Team Members and Modules

| Name | Student ID | Module |
| :--- | :--- | :--- |
| Muhammad Arsyad Avmeilputra | 2506556246 | Analytics & Dashboards |
| Dihya Fauzan Haryadi | 2506637003 | Profile |
| Kenaz Shidqi Baswara | 2506558144 | Reward System |
| Delitha Theodora | 2506553585 | Educational Hub |
| Goran Adriano Tamrella | 2506558251 | Reporting & Mapping |
| Sorush Baghertash | 2606816434 | Task Dispatch |

### Module Scope

| Module | Mobile page | What it covers |
| :--- | :--- | :--- |
| Reporting & Mapping | Waste Reports | Lists waste reports as cards or as severity-coloured pins on an OpenStreetMap map, with search and type/severity/status filters. Signed-in users can post a report (pick the spot on the map; city and district fill in automatically) and edit or delete their own. Staff can manage any report. |
| Profile | Profile | Shows the signed-in user's username, role, email, points and rank. The email and rank visibility can be updated. |
| Reward System | Rewards | Shows points, current rank, the next rank, the points still needed, and the points earned per report. Rank visibility is changed on the Profile page. |
| Educational Hub | Educational Hub | Lists articles as cards, with All/Saved tabs, a topic filter and search as you type. An article page shows the full text, Like and Save buttons, and the comments. Signed-in users can like, save (or double-tap the article to like it), comment and write articles; authors (and staff) can edit or delete their own. Likes and saves show at once and are undone if the server refuses. Writing has two steps, Write and Preview, and asks before throwing away unsaved text. Tablets get two columns of cards. |
| Analytics & Dashboards | Analytics | Shows total and resolved reports, broken down by waste type, severity and city. Users can save their own filter presets. |
| Task Dispatch | Task Dispatch | Lets officials see unclaimed reports, then claim, update, close or release collection tasks. |

## User Roles

| Role | Can do |
| :--- | :--- |
| Visitor (not signed in) | Browse waste reports, articles, comments and the analytics summary. |
| Citizen (`USERS`) | Everything a visitor can do. They can also post reports to earn points, manage their profile and rewards, write, like, save and comment on articles, and save analytics presets. |
| Organization (`ORGANIZATION`) | Same as a citizen. The analytics data and presets support their campaigns. |
| Official / Government (`OFFICIAL`) | Same as a citizen. They can also claim, update, close and release collection tasks. |
| Administrator (staff) | Manages content and users. Staff accounts can moderate any report or article and can also dispatch tasks. |

---

## Architecture

```mermaid
flowchart LR
    subgraph app["Flutter app"]
        screens["Module screens<br/>(lib/screens)"]
        store["ArticleStore<br/>(Provider, Educational Hub)"]
        api["ApiService<br/>(lib/services)"]
        auth["AuthService<br/>(login token)"]
        screens --> store
        screens --> api
        store --> api
        auth --> api
    end
    subgraph web["Django website (PWS)"]
        drf["REST API /api/v1/<br/>auth, throttling, serializers"]
        errors["One error format<br/>(every error has detail)"]
        docs["/api/docs/<br/>Swagger and ReDoc"]
        db[("Database")]
        drf --> db
        drf --> errors
        drf -.-> docs
    end
    api -- "HTTPS + JSON<br/>Authorization: Token" --> drf
```

- **One base theme** (`lib/theme/app_theme.dart`) gives every module the website's palette, the Manrope font and the same page transition.
- **One API client** (`ApiService`) sends every request, adds the login token, and turns errors into `ApiException` / `ApiValidationException`.
- **Shared state where it matters:** the Educational Hub keeps its articles in an `ArticleStore` (`ChangeNotifier` + `provider`). The article page reports likes, saves, comments and deletes to it, so the list is up to date when you go back without loading it again.
- **Continuous integration:** every pull request runs `flutter analyze` and `flutter test` on GitHub Actions (`.github/workflows/flutter.yml`).

## Integration with the Django Web Service

The Django project now has a REST API under `/api/v1/`. It is built with Django REST Framework, following Tutorial 07. Each Django app has these files:

- `serializers.py`: ModelSerializers that turn models into JSON. They validate input with the same rules as the website's forms.
- `api_views.py`: function views using `@api_view`, `@authentication_classes` and `@permission_classes`. Every view accepts both the website's session and the mobile app's token (`TokenAuthentication`). Object-level checks reuse the website's own rules: only the owner or staff can edit a report or article, and only officials can dispatch tasks.
- `api_urls.py`: routes included from `foodprint/urls.py`.
- `tests_api.py`: `APITestCase` tests for permissions, validation, and the success and error responses.

### Data flow in the app

1. A page starts a `Future` from `ApiService` (`lib/services/api_service.dart`) in `initState` (the Educational Hub asks its `ArticleStore`, which calls `ApiService`).
2. `ApiService` sends the request to the Django API with the `http` package. When the user is logged in, it adds `Authorization: Token <key>` to every request.
   - A non-2xx response becomes an `ApiException` that carries the status code and the server's `detail` message. A `400` with field errors becomes an `ApiValidationException`, so forms can show each error under its field, and screens with a single message show the server's `detail`.
3. The JSON is converted into a model class through its `fromJson` factory (`lib/models/`).
4. A `FutureBuilder` shows one of these states:
   - a loading state;
   - an error state with a retry button, or a "Log in required" state with a **Log in** button for `401`/`403`;
   - an empty state;
   - the data itself.

### Endpoints

| Module | Method and path | Access |
| :--- | :--- | :--- |
| Mobile sign-in | `POST /api/v1/auth/register/` | Anyone. Creates an account with the website's sign-up rules (max 20 an hour per address). |
| | `POST /api/v1/auth/login/` | Anyone. Returns a token for `Authorization: Token <key>`. |
| | `POST /api/v1/auth/logout/` | Signed in (token) |
| Reporting & Mapping | `GET, POST /api/v1/reports/` | Anyone can read. Only signed-in users can create. |
| | `GET, PUT, PATCH, DELETE /api/v1/reports/<id>/` | Anyone can read. Only the owner or staff can change. |
| Profile | `GET, PATCH /api/v1/profile/` | Signed in |
| Reward System | `GET /api/v1/rewards/` | Signed in |
| | `POST /api/v1/rewards/toggle-rank/` | Signed in |
| Educational Hub | `GET, POST /api/v1/learn/articles/` (`?q=`, `?category=`) | Anyone can read. Only signed-in users can create. |
| | `GET, PUT, PATCH, DELETE /api/v1/learn/articles/<id>/` | Anyone can read. Only the author or staff can change. |
| | `POST /api/v1/learn/articles/<id>/like/` | Signed in |
| | `POST /api/v1/learn/articles/<id>/favorite/` | Signed in |
| | `GET, POST /api/v1/learn/articles/<id>/comments/` | Anyone can read. Only signed-in users can comment (same duplicate check and cooldown as the website). |
| | `GET /api/v1/learn/articles/saved/` (`?q=`, `?category=`) | Signed in, own saved articles only |
| Analytics & Dashboards | `GET /api/v1/analytics/summary/` (`?preset=`) | Anyone |
| | `GET, POST /api/v1/analytics/presets/` | Signed in, own presets only |
| | `GET, PUT, PATCH, DELETE /api/v1/analytics/presets/<id>/` | Signed in, own presets only |
| Task Dispatch | `GET /api/v1/tasks/pending/` | Officials and staff |
| | `GET /api/v1/tasks/` (`?show=closed`) | Officials and staff |
| | `POST /api/v1/tasks/claim/<report_id>/` | Officials and staff |
| | `GET, PATCH /api/v1/tasks/<id>/` | The task's official or staff |
| | `POST /api/v1/tasks/<id>/close/` | The task's official or staff |
| | `POST /api/v1/tasks/<id>/release/` | The task's official or staff |

Across the whole API:

- **Documentation** is generated from the code with drf-spectacular: Swagger UI at [`/api/docs/`](https://delitha-theodora-foodprint.pws.cs.ui.ac.id/api/docs/), ReDoc at `/api/redoc/` and the OpenAPI schema at `/api/schema/`.
- **Rate limits:** 300 requests a minute for guests and 1200 for signed-in users, plus stricter limits on likes, comments and sign-ups. Going over answers `429` with a `detail` message.
- **Errors** always have a `detail` message the app can show as it is. Field errors keep DRF's `{"field": ["message"]}` shape next to it. Unexpected server errors are logged and answered as JSON `500`.

The browsable API is available in a web browser at `/api/v1/...`. You can sign in to it through `/api-auth/login/`.

### Current limitations

- The login token is kept in memory, so restarting the app logs you out.

---

## Running the App

Start the Django server first:

```bash
cd foodprint            # the Django repository
pip install -r requirements.txt
python manage.py migrate
python manage.py runserver
```

Then run the Flutter app. The API address is set at build time with `API_BASE_URL`. Debug runs default to `http://localhost:8000`; release builds (the APK) default to the deployed website.

```bash
flutter pub get

# Chrome (uses the default http://localhost:8000)
flutter run -d chrome

# Android emulator (10.0.2.2 is the host machine as seen from the emulator)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000

# Against the deployed website
flutter run --dart-define=API_BASE_URL=https://delitha-theodora-foodprint.pws.cs.ui.ac.id

# Release APK (talks to the deployed website)
flutter build apk --release
```

Run the checks:

```bash
flutter analyze --no-fatal-infos
flutter test
```

GitHub Actions runs the same two commands on every pull request.

---

## Links

- **Figma (design system and mobile designs):** https://www.figma.com/design/YhBHWR2GkBsFA9nxRpUpa3/Design-System-%7C-FoodPrint
  - Educational Hub (mobile screens, page "03 — Final UI"): https://www.figma.com/design/YhBHWR2GkBsFA9nxRpUpa3/Design-System-%7C-FoodPrint?node-id=149-1171
  - Educational Hub (clickable flow, page "04 — Prototype & Flows"): https://www.figma.com/design/YhBHWR2GkBsFA9nxRpUpa3/Design-System-%7C-FoodPrint?node-id=152-3593
  - Website design system: https://www.figma.com/design/YhBHWR2GkBsFA9nxRpUpa3/Design-System-%7C-FoodPrint?m=auto&t=FHjPyd1u4x7syHwU-1
- **APK download:** https://github.com/PBP-Group-KKI2/foodprint_mobile/releases/latest
- **Promo video:** https://youtu.be/d8jN6w01Kb0
- **API documentation:** https://delitha-theodora-foodprint.pws.cs.ui.ac.id/api/docs/

---

## Data Source

- The app's data (waste reports, articles, comments, analytics, rewards and collection tasks) is created by FoodPrint users and stored in the Django database. The app reads and writes it through the REST API above.
- The website's global food waste figures come from Our World in Data, "Food waste per capita": https://ourworldindata.org/grapher/food-waste-per-capita

---

## AI Disclosure

Each member describes their own use of AI tools for the mobile app.

### Delitha Theodora — Educational Hub, API Integration and Release

- **Tools:** Claude Code (in VS Code), Figma (including Claude's Figma connection), Flutter/Dart, Django REST Framework, Git and GitHub.

- **How I used them:**
  - **Planning and implementation:** I studied the tutorials and rubric to break down my Educational Hub requirements into screens, API calls, and tests. I worked through the implementation with Claude Code, using it to help write and improve parts of the Flutter screens, article API integration, and tests while reviewing the code and understanding how each part worked.
  - **Coding and debugging:** I worked on integrating the Educational Hub with the Django REST API, checking how data was retrieved, processed, and displayed in the app. I also investigated integration issues that appeared after merging everyone's work, including crashes caused by two different Material libraries.
  - **UI/UX and Figma:** I worked on adapting the existing FoodPrint website's design for the mobile Educational Hub. I used the group's Figma design system, created and organized the corresponding mobile frames, and checked that the designs matched the Flutter implementation.
  - **Integration and release:** I helped integrate the group's modules through GitHub pull requests, checked branch integration, worked on deploying the API, and built and tested the release APK.
  - **Final improvements:** I used Claude Code to review the application against the grading rubric, identify gaps, and work through the improvements I selected. For the Educational Hub, I improved state management using Provider, added optimistic Like/Save interactions, search-as-you-type, double-tap to like, a two-step Write and Preview form, a tablet-friendly layout, and animations. On the Django backend, I worked on improving the API documentation, adding rate limits, standardizing error responses, and implementing a sign-up endpoint. I also contributed to app-wide improvements, including font consistency, wording, the launcher icon, and CI for the team. I reviewed and tested the changes to make sure they worked with the existing implementation.

- **What I checked and fixed by hand:**
  - Made key implementation and design decisions, including using token authentication, giving the Educational Hub its own theme, and reusing the shared login page.
  - Reviewed the article interaction flow and found a bug where a guest who logged in from the article page could accidentally undo an earlier like. I helped investigate the issue and verified the fix with a regression test.
  - Reviewed Git changes and caught a formatting operation that unintentionally modified a teammate's files, which I made sure was undone.
  - Checked the implementation through tests, requests to the actual Django API, and release builds instead of relying only on generated code or explanations.
  - Reviewed every change before it was committed, approved each commit myself, and asked for explanations when something was unclear to me (for example why `pubspec.lock` is committed, and why the iOS icon could not be tested without a full Xcode install).
  - Deployed the API to PWS myself and tested the release APK on the emulator with my own account.

- **Limitations I noticed:** AI-assisted implementation did not always account for problems that only appeared after integrating everyone's branches. I also found that its initial plans could miss existing project conventions and integration details. This meant I still needed to inspect the code, make decisions, debug issues, and verify the final application myself. One planned fix also turned out to be for a bug that had already been fixed, so its plans had to be checked against the actual code before acting on them.

### Muhammad Arsyad Avmeilputra — Analytics & Dashboards

**AI tool used**: Gemini (through browser)

For this project, I used Gemini to help me go through the development process, specifically completing the Analytics page. The base page was already prepared, the data from Django website were successfully transfered and can be shown at the page, so my job was to implement the preset filter's CRUD feature. Compare to the Midterm Project, I acquired more assistance from Gemini in this development process since I had less experience with Flutter language.

**What Gemini assist me with:**
- Helped the ***implementation of the codes*** for the preset filter CRUD, which includes the creation of the drawer that stores the saved presets and the form used to create a preset. Also, the filtering process itself, on how it applies and how it could filter the data. 
- Helped the ***implementation of the test files***, on how it would be and what should it test.
- ***Debugging and determining the cause of errors*** that I can't understand by myself.

The decision on how the result would be was still my decision. The codes that Gemini helped implement still get modified by me so the result would be like I initially planned. I also manually check the result to ensure that the functionality is still what I initially expected and be similiar (although not too similiar) to the Django app version. I also tried to atleast understand the flow or how the code (that Gemini helped implement) works.

### Dihya Fauzan Haryadi — Profile

- **Tools:** Google Gemini

- **How I used them:**
  - **Planning and implementation:** I used AI assistance to structure the Profile screen layout (user avatar, role badge, points/rank stats, and email details), build the Edit Profile dialog (`email`, `show_email`, and `show_rank` toggles), and create a dedicated `RegisterPage` with role selection (`USERS`, `ORGANIZATION`, `OFFICIAL`).
  - **Coding and debugging:** I used AI to troubleshoot local environment issues, resolve `material_ui` vs. `flutter/material` localization crashes, fix CORS/authentication errors (`403 Forbidden` and `500 IntegrityError`) between Flutter Web and Django REST Framework, and wire `LoginPage` and `RegisterPage` into the token-based `AuthService` flow.
  - **Integration and version control:** I used AI guidance to resolve Git merge conflicts with `develop`, safely stash and migrate changes across branches (`develop` to `profile`), and keep platform-generated files (`generated_plugins.cmake`, `pubspec.lock`) out of commits.

- **Limitations I noticed:** AI suggestions initially used lowercase role keys and assumed a `reportcount` field from an outdated local SQLite schema, which caused database constraint and role-display mismatches until I inspected `main/models.py`, reset the local database migrations, and aligned the exact field names manually.

Throughout the development, i manually checked my module code to how it is appeared in the web and looked for ways to improve the web to make it more user friendly. The use of AI is to help solving errors, conflicts, and to help with the tempo of the work with another module.

### Kenaz Shidqi Baswara — Reward System

- **Tools:** Google Gemini, VS code, GitHub, Gitbash, Powershell

- **What I Used With Them:**
  - **Reward system logic:** Designing and wiring up the points-based reward mechanics—such as rank thresholds, fetching reward data from the API, and incrementing points when reports are submitted.
  - **Syntax error solving:** Tracking down and fixing Dart and Flutter compiler or analyzer issues, including type mismatches, const constructor rules, missing type references, and widget return-type errors.

- **What I Manually Handle:**
  - **Git push and branching:** Managing feature branches such as switching branches to keep the code clean, committing changes with a straightforward sentence, and pushing commits to the corresponding remote repository.
  - Installing necessary dependencies for flutter project's package requirement.
  - **Flutter analyze test:** Running static analysis and checks across the codebase to catch warnings, lint issues, and type problems before wrapping up changes.

### Goran Adriano Tamrella — Reporting & Mapping and Mobile Login

**Tool:** Claude (Anthropic), on claude.ai and as Claude Code in VS Code.

I used Claude as a coding assistant throughout the mobile phase. Most of the Flutter code for my module, and the Django code for mobile login, was first drafted by Claude. I then applied it, tested it and integrated it into the team's codebase.

**How I used it:**
- **Code generation:** drafting the Flutter code for my Reporting & Mapping module: the report model and filters, list and map views (`flutter_map` with OpenStreetMap), filter bar, report detail page, location picker with city/district auto-fill, the create/edit form and delete flow, and the unit and widget tests.
- **Mobile login:** drafting the token-based login on the Django side (`POST /api/v1/auth/login/`, logout, `TokenAuthentication` on the report endpoints, the `can_manage` field and its tests) and the matching Flutter side (`AuthService`, sign-in page, and `ApiService` sending the token automatically).
- **Understanding the codebase:** reading the team's Django and Flutter repositories to see what Checkpoint 1 already had, which endpoints existed, and how other modules used my report model and card widget.
- **Debugging and Git help:** explaining errors (a missing package in the wrong virtual environment, branch-switch conflicts, a duplicate method after a merge) and walking me through branches, pull requests, merging, and setting up the `develop` branch.
- **Checking merges:** simulating merges between my branches and teammates' branches to find conflicts before they happened, and suggesting how to resolve them.

**What I did myself:**
- Decided what the mobile module needed to match my web module (map with pins, filters, create/edit/delete, owner/staff permissions) and asked for specific features such as dropping a pin on the map to report.
- Applied the code, ran `flutter analyze`, `flutter test` and the Django test suite, and tested every flow by hand in Chrome against my local Django server (sign-in, posting a report, editing, deleting, filters, map view).
- Managed my own branches and pull requests, merged my login into `feat/finalize` after getting Arsyad's approval, set up `develop` in both repositories, and moved my mobile PR there.
- Coordinated with teammates: shared the login so other modules could use it.

### Sorush Baghertash — Task Dispatch

**Tool:** Claude (Anthropic), including Claude Code in VS Code.

I designed and built the Task Dispatch System module myself and used Claude as a supporting tool along the way.

What I did myself:
- Designed the module: which roles can view, claim, update, and close tasks, and how a task moves from pending to closed.
- Planned the structure of the screens, models, and the connection between the mobile app and the Django backend.
- Wrote and changed large parts of the implementation myself, and reviewed, adapted, and integrated every piece of AI-suggested code before it went into the project.
- Tested all features manually and fixed the remaining bugs before each PR.
- Handled merging and coordinated changes with my teammates.

How I used AI:
- Asking for explanations of Flutter and Django concepts I was not yet familiar with.
- Generating drafts for some parts of the module, which I then reworked to fit my design.
- Understanding error messages and finding possible fixes while debugging.
