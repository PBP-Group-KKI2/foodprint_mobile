# FoodPrint Mobile

**FoodPrint** is a food waste reporting and data platform. Citizens report the food waste they find around them. Officials claim and clear those reports. Organizations and local governments use the collected data to plan their actions. The app also teaches people how to sort and reduce food waste.

This repository holds the Flutter mobile app. It talks to the existing FoodPrint Django website through a REST API built with Django REST Framework (DRF).

- Website: https://delitha-theodora-foodprint.pws.cs.ui.ac.id
- Django repository: https://github.com/PBP-Group-KKI2/foodprint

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
| Educational Hub | Educational Hub | Lists articles as cards, with All/Saved tabs, search and a topic filter. An article page shows the full text, Like and Save buttons, and the comments. Signed-in users can like, save, comment and write articles; authors (and staff) can edit or delete their own. Uses the website's look (Manrope font, pill buttons, dashed empty states). |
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

## Integration with the Django Web Service

The Django project now has a REST API under `/api/v1/`. It is built with Django REST Framework, following Tutorial 07. Each Django app has these files:

- `serializers.py`: ModelSerializers that turn models into JSON. They validate input with the same rules as the website's forms.
- `api_views.py`: function views using `@api_view`, `@authentication_classes` and `@permission_classes`. Every view accepts both the website's session and the mobile app's token (`TokenAuthentication`). Object-level checks reuse the website's own rules: only the owner or staff can edit a report or article, and only officials can dispatch tasks.
- `api_urls.py`: routes included from `foodprint/urls.py`.
- `tests_api.py`: `APITestCase` tests for permissions, validation, and the success and error responses.

### Data flow in the app

1. A page starts a `Future` from `ApiService` (`lib/services/api_service.dart`) in `initState`.
2. `ApiService` sends the request to the Django API with the `http` package. When the user is logged in, it adds `Authorization: Token <key>` to every request.
   - A non-2xx response becomes an `ApiException` that carries the status code and the server's `detail` message. A `400` with field errors becomes an `ApiValidationException`, so forms can show each error under its field.
3. The JSON is converted into a model class through its `fromJson` factory (`lib/models/`).
4. A `FutureBuilder` shows one of these states:
   - a loading state;
   - an error state with a retry button, or a "Log in required" state with a **Log in** button for `401`/`403`;
   - an empty state;
   - the data itself.

### Endpoints

| Module | Method and path | Access |
| :--- | :--- | :--- |
| Mobile sign-in | `POST /api/v1/auth/login/` | Anyone. Returns a token for `Authorization: Token <key>`. |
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

The browsable API is available in a web browser at `/api/v1/...`. You can sign in to it through `/api-auth/login/`.

### Current limitations

- The login token is kept in memory, so restarting the app logs you out.
- The **Sign up** link on the login page calls `POST /api/v1/auth/register/`, which the Django API does not have yet. Accounts are created on the website for now.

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
flutter analyze
flutter test
```

---

## Links

- **Figma (design system and mobile designs):** https://www.figma.com/design/YhBHWR2GkBsFA9nxRpUpa3/Design-System-%7C-FoodPrint
  - Educational Hub (mobile screens, page "03 — Final UI"): https://www.figma.com/design/YhBHWR2GkBsFA9nxRpUpa3/Design-System-%7C-FoodPrint?node-id=149-1171
  - Educational Hub (clickable flow, page "04 — Prototype & Flows"): https://www.figma.com/design/YhBHWR2GkBsFA9nxRpUpa3/Design-System-%7C-FoodPrint?node-id=152-3593
  - Website design system: https://www.figma.com/design/YhBHWR2GkBsFA9nxRpUpa3/Design-System-%7C-FoodPrint?m=auto&t=FHjPyd1u4x7syHwU-1
- **APK download:** https://github.com/PBP-Group-KKI2/foodprint_mobile/releases/latest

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

- **What I checked and fixed by hand:**
  - Made key implementation and design decisions, including using token authentication, giving the Educational Hub its own theme, and reusing the shared login page.
  - Reviewed the article interaction flow and found a bug where a guest who logged in from the article page could accidentally undo an earlier like. I helped investigate the issue and verified the fix with a regression test.
  - Reviewed Git changes and caught a formatting operation that unintentionally modified a teammate's files, which I made sure was undone.
  - Checked the implementation through tests, requests to the actual Django API, and release builds instead of relying only on generated code or explanations.

- **Limitations I noticed:** AI-assisted implementation did not always account for problems that only appeared after integrating everyone's branches. I also found that its initial plans could miss existing project conventions and integration details. This meant I still needed to inspect the code, make decisions, debug issues, and verify the final application myself.

### Muhammad Arsyad Avmeilputra — Analytics & Dashboards

_To be written by Arsyad._

### Dihya Fauzan Haryadi — Profile

_To be written by Dihya._

### Kenaz Shidqi Baswara — Reward System

_To be written by Kenaz._

### Goran Adriano Tamrella — Reporting & Mapping

_To be written by Goran._

### Sorush Baghertash — Task Dispatch

_To be written by Sorush._
