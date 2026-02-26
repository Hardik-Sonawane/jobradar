# JobRadar 🎯

**JobRadar** is a powerful, real-time job aggregation and analysis platform built with a high-performance Go backend and a sleek, responsive Flutter mobile application. It streamlines the job hunt by scraping multiple sources concurrently and leveraging AI-driven resume matching and cover letter generation.

---

## 🏗️ Architecture

JobRadar uses a modern client-server architecture designed for speed and scalability:

*   **Backend (Go/Golang)**: A lightning-fast REST API server that manages concurrent web scraping, PDF resume parsing, in-memory caching, and LLM integrations. It acts as the central intelligence engine, normalizing job data from various platforms.
*   **Frontend (Flutter/Dart)**: A cross-platform mobile application featuring a stunning dark-mode UI with neon accents. It provides a lag-free experience, handling complex state management for job filtering, sorting, and user application tracking.
*   **Web Dashboard (HTML/JS)**: Included in the backend is a lightweight browser-based dashboard (`http://localhost:8080`) specifically for rapid API testing without needing to compile the mobile app.

---

## ✨ Key Features

### 🔍 Real-Time Job Aggregation (Scrapers)
JobRadar doesn't rely on stale database dumps. When a search is triggered, the Go backend fires off concurrent goroutines to scrape real-time data from:
*   Internshala
*   TimesJobs
*   Shine.com
*   Lever (Company Career Pages)
*   Greenhouse (Company Career Pages)
*   Workday (Company Career Pages)
*   Arbeitnow (Remote Tech Jobs)
*   Jobicy (Remote Engineering Jobs)

Results are deduplicated in milliseconds before returning to the client.

### 🧠 AI Resume Matcher
Users can upload their PDF resumes directly through the app. 
1. The Go backend extracts text from the PDF.
2. A keyword analysis identifies skills.
3. The server then pulls jobs matching those skills and scores every single job against the resume.
4. The UI displays an exact **% Resume Match Score**, alongside tags for `Matched` and `Missing` skills for every job card.

### ✍️ AI Cover Letter Generator
Every job card features an "Auto Cover Letter" button. Triggering this sends the job's title, company, required skills, and the user's experience level to the backend `/api/cover-letter` endpoint, which utilizes an LLM (Large Language Model) integration to instantly draft a highly targeted, personalized cover letter displayed in a bottom-sheet modal.

### 📊 Application Tracker (Kanban Board)
JobRadar isn't just a search engine; it's a CRM for job hunters. The app includes a dedicated `TrackerScreen`.
*   Users can save jobs locally.
*   Jobs can be seamlessly moved between stages: **Saved ➔ Applied ➔ Interviewing ➔ Offers**.
*   State is maintained persistently using local `SharedPreferences`.

### 🎛️ Advanced Filtering Engine
Both the Backend and Frontend support deep filtering to cut through the noise:
*   **Remote Only**: Only returns jobs allowing remote work.
*   **Experience Level**: Isolates "Fresher/Entry Level" or "Senior/Lead" roles.
*   **Job Type**: Instantly separates Full-time, Contract, and Internships.
*   **Sorting**: Sort by "Recent" (calculating timestamps across sources) or by "Relevance" (Match Score).

### 🚀 High-Performance Caching
To prevent IP bans from scrapers and ensure a snappy UX, the backend utilizes an intelligent In-Memory Cache with a 15-minute Time-to-Live (TTL). Repeated identical searches (factoring in filters) hit the RAM directly, responding in ~2ms.

---

## 🛠️ Tech Stack & Dependencies

**Backend (c:\jobradar\backend)**
*   **Language**: Go 1.21+
*   **pdf Parser**: `github.com/ledongthuc/pdf`
*   **Caching**: Native Go `sync.RWMutex` Map
*   **Concurrency**: Go Routines & WaitGroups

**Frontend (c:\jobradar\mobile)**
*   **Framework**: Flutter SDK
*   **HTTP Methods**: `http` package
*   **Local Storage**: `shared_preferences`
*   **UI/Design**: `google_fonts` (Syne, DMSans, DMMono)
*   **File Access**: `file_picker`

---

## ⚡ Getting Started (Local Development)

### 1. Start the Go Backend
Ensure you have Go installed on your machine.
```bash
cd backend
go mod tidy
go build -o jobradar.exe
./jobradar.exe
```
*The server will boot on port 8080.*

### 2. Run the Flutter App
Ensure you have the Flutter SDK and an Android/iOS emulator running (or a connected physical device).
```bash
cd mobile
flutter pub get
flutter run
```

### 3. (Alternative) Use the Web Tester
If you don't have Flutter installed, you can still test the entire system's logic!
Simply start the Go Backend and visit **`http://localhost:8080`** in Google Chrome to access the JobRadar Web API Dashboard.
