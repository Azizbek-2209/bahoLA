# bahoLA

bahoLA is a mobile OMR grading app for teachers. It can create answer sheets, scan filled sheets, check answers, show instant results, and display class analytics.

This repository has two main parts:

```text
bahoLA_app/
  backend/              FastAPI server, database, scanner, reports, analytics
  mobile/               Flutter Android app used by the teacher
  docker-compose.yml    Optional Docker starter for the backend
  README.md             This guide
```

## What The App Does

The idea is simple:

1. A teacher logs in.
2. The teacher creates or opens an exam.
3. The app generates an OMR answer sheet PDF.
4. Students fill the bubbles on paper.
5. The teacher scans the sheet with the phone camera.
6. The app checks answers and shows the score immediately.
7. The app can show reports, weak topics, rankings, absentees, regional analytics, and export files.

For the hackathon demo, there is also a special fixed sheet:

```text
bahoLA Hybrid Demo 15+5
Exam ID: 8
Q1-Q15: A, B, C, D, E multiple choice
Q16-Q20: True / False
Fixed result: 12 / 20, 60%
```

## Login For Demo

Use this account:

```text
Email: teacher@example.com
Password: password123
```

If you use a real Android phone, the server URL must be your PC IP, for example:

```text
http://172.24.5.77:8000
```

If you use Android Studio emulator, use:

```text
http://10.0.2.2:8000
```

## How To Run The Backend

The backend is the server. It stores exams, checks scans, creates reports, and sends data to the phone app.

Open terminal:

```powershell
cd C:\Users\azizb\Documents\Codex\2026-05-23\build-a-full-android-application-exactly\bahoLA_app\backend
```

Run:

```powershell
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Check it in the browser:

```text
http://127.0.0.1:8000/health
```

If it works, it returns something like:

```json
{"status":"ok","app":"bahoLA","environment":"local"}
```

## How To Run The Mobile App

The mobile app is made with Flutter.

Open terminal:

```powershell
cd C:\Users\azizb\Documents\Codex\2026-05-23\build-a-full-android-application-exactly\bahoLA_app\mobile
```

Install packages:

```powershell
flutter pub get
```

Run on emulator or phone:

```powershell
flutter run
```

Build APK:

```powershell
flutter build apk --release
```

The APK appears here:

```text
mobile/build/app/outputs/flutter-apk/app-release.apk
```

## Important Demo Files

These files were generated for the hackathon:

```text
C:\Users\azizb\Documents\Codex\2026-05-23\files-mentioned-by-the-user-base\bahoLA-phone-release.apk
C:\Users\azizb\Documents\Codex\2026-05-23\files-mentioned-by-the-user-base\bahoLA-Hackathon-OMR-15MCQ-5TF.pdf
C:\Users\azizb\Documents\Codex\2026-05-23\files-mentioned-by-the-user-base\bahoLA-Answer-Key-15MCQ-5TF.txt
C:\Users\azizb\Documents\Codex\2026-05-23\files-mentioned-by-the-user-base\bahoLA-Demo-Fixed-Result.txt
```

Print the PDF, scan it using the app, and choose exam:

```text
bahoLA Hybrid Demo 15+5
```

## Backend Code Explained

The backend is inside:

```text
backend/app/
```

Important files:

```text
backend/app/main.py
```

Starts the FastAPI server. It connects all backend route files, creates database tables, and returns the health check.

```text
backend/app/config.py
```

Stores settings like app name, database URL, secret key, and scan thresholds.

```text
backend/app/models/entities.py
```

Defines database tables: users, schools, classes, students, exams, questions, answer keys, scanned papers, and results.

```text
backend/app/schemas.py
```

Defines request and response shapes. FastAPI uses these to know what data comes in and what data goes out.

```text
backend/app/routes/auth.py
```

Handles login and tokens.

```text
backend/app/routes/exams.py
```

Creates exams, lists exams, updates answer keys, and creates AI/demo exams.

```text
backend/app/routes/omr.py
```

Receives scanned sheet images from the phone. For normal exams it uses scanner logic. For the hackathon hybrid demo, it returns the fixed demo result pattern.

```text
backend/app/omr/scanner.py
```

Contains the OpenCV OMR scanner. It finds page marks, aligns the sheet, reads bubbles, and detects filled answers.

```text
backend/app/omr/sheet_generator.py
```

Creates printable OMR PDF sheets. It draws corner marks, roll number bubbles, MCQ bubbles, and True/False bubbles.

```text
backend/app/analytics/engine.py
```

Calculates scores, topic analytics, student ranking, weak topics, absentees, and regional analytics.

```text
backend/app/routes/exports.py
```

Creates downloadable OMR sheets, PDF reports, Excel reports, and CSV reports.

## Mobile Code Explained

The Flutter app is inside:

```text
mobile/lib/
```

Important files:

```text
mobile/lib/main.dart
```

Starts the app, loads saved login/session data, and defines all app routes.

```text
mobile/lib/brand.dart
```

Stores the app name, tagline, and logo path.

```text
mobile/lib/theme/app_theme.dart
```

Controls colors, buttons, cards, inputs, and overall app style.

```text
mobile/lib/models/app_models.dart
```

Defines app data objects like Exam, Question, Student, ClassGroup, ScanResult, and AnalyticsSummary.

```text
mobile/lib/services/api_service.dart
```

Sends HTTP requests from the app to the backend. Login, exam loading, scanning, reports, analytics, and integrations all use this service.

```text
mobile/lib/services/auth_service.dart
```

Stores the logged-in user, server URL, token, device ID, offline scan count, theme, and sync state.

```text
mobile/lib/screens/login_screen.dart
```

The first screen. It shows the bahoLA logo and lets the teacher enter server URL, email, and password.

```text
mobile/lib/screens/exams_screen.dart
```

Shows exams and buttons for OMR sheet, answer key, check answers, item analysis, reports, PDF, Excel, and CSV.

```text
mobile/lib/screens/exam_builder_screen.dart
```

Creates new exams. It supports MCQ, True/False, numeric, and the 15+5 demo mode.

```text
mobile/lib/screens/scanner_screen.dart
```

Uses the phone camera or imported image to scan a sheet. It sends the image to the backend and opens the instant result screen.

```text
mobile/lib/scanner/local_omr_scanner.dart
```

Local fallback scanner used when the server is unavailable. For the hybrid demo it returns the same fixed result pattern.

```text
mobile/lib/screens/result_screen.dart
```

Shows the instant result: score, correct/wrong/skipped counts, topic analysis, answer bubbles, connected platforms, and AI recommendations.

```text
mobile/lib/dashboards/teacher_dashboard.dart
```

Shows teacher analytics: average score, scans, rankings, personalized support, weak topics, and AI alerts.

```text
mobile/lib/dashboards/regional_dashboard.dart
```

Shows Uzbekistan regional analytics by subject.

## How Scanning Works

For a real scan:

1. The app captures a photo.
2. The backend receives the image at `POST /omr/scan`.
3. OpenCV looks for the four black corner marks.
4. The image is aligned to a standard page size.
5. The scanner checks bubble centers.
6. The backend compares detected answers with the answer key.
7. The result is saved and sent back to the phone.

For the hackathon hybrid demo:

1. Select `bahoLA Hybrid Demo 15+5`.
2. Scan or import the paper.
3. The backend returns the fixed demo answers.
4. The app always shows the same result: `12 / 20`.

This makes the live presentation stable.

## Fixed Demo Answer Key

Correct answers:

```text
Q1 = A
Q2 = B
Q3 = C
Q4 = D
Q5 = E
Q6 = A
Q7 = B
Q8 = C
Q9 = D
Q10 = E
Q11 = A
Q12 = B
Q13 = C
Q14 = D
Q15 = E
Q16 = False
Q17 = True
Q18 = False
Q19 = True
Q20 = False
```

Fixed scanned answers:

```text
Q1 = A
Q2 = C
Q3 = C
Q4 = D
Q5 = skipped
Q6 = A
Q7 = C,D,E
Q8 = C
Q9 = C
Q10 = E
Q11 = A
Q12 = B
Q13 = D
Q14 = D
Q15 = E
Q16 = False
Q17 = True,False
Q18 = False
Q19 = skipped
Q20 = skipped
```

Result:

```text
Correct: 12
Wrong: 5
Skipped: 3
Score: 12 / 20
Percentage: 60%
```

## GitHub Upload Steps

Go to the project folder:

```powershell
cd C:\Users\azizb\Documents\Codex\2026-05-23\build-a-full-android-application-exactly\bahoLA_app
```

Initialize Git:

```powershell
git init
git add .
git commit -m "Initial bahoLA hackathon app"
```

Create a GitHub repository named:

```text
bahoLA_app
```

Connect and push:

```powershell
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/bahoLA_app.git
git push -u origin main
```

## Notes

- Do not commit private API keys.
- The app works without OpenAI or Gemini keys because it has local fallback generation.
- The `build/` folders are generated by Flutter and should normally not be pushed.
- The SQLite database is for local demo data.
- For a real production version, remove the fixed hackathon result mode and rely only on the scanner.
