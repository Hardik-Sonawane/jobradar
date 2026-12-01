# 🎯 JobRadar

Real-time job search across multiple sources, with resume matching, AI cover letters and an application tracker. A Go backend and a Flutter mobile app.

![Go](https://img.shields.io/badge/backend-Go-00ADD8?logo=go&logoColor=white)
![Flutter](https://img.shields.io/badge/mobile-Flutter-02569B?logo=flutter&logoColor=white)
![Docker](https://img.shields.io/badge/deploy-Docker-2496ED?logo=docker&logoColor=white)
![Status](https://img.shields.io/badge/status-in%20development-yellow)

> 📸 **Screenshots / demo coming soon.** Add images to a `docs/` folder and link them here:
>
> | Search | Resume match | Tracker |
> |--------|--------------|---------|
> | _screenshot_ | _screenshot_ | _screenshot_ |
>
> 🎬 Demo video: _link here_

---

## ✨ Features

- 🔍 **Live job aggregation.** One search fires concurrent scrapers (goroutines) and merges and deduplicates the results.
  Sources: Internshala, TimesJobs, Shine, Lever, Greenhouse, Workday, Arbeitnow and Jobicy.
- 🧠 **Resume matcher.** Upload a PDF resume. The backend extracts the text, finds skills by keyword, and scores jobs against it. Each job card shows a **% match** with `Matched` and `Missing` skill tags.
- ✍️ **AI cover letters.** An "Auto Cover Letter" button on each job calls `/api/cover-letter`, which uses the Groq API (`llama-3.3-70b-versatile`) to draft a letter.
- 📊 **Application tracker.** Move saved jobs through **Saved ➔ Applied ➔ Interviewing ➔ Offers**. Stored locally with `shared_preferences`.
- 🎛️ **Filters and sorting.** Remote only, experience level, job type (full-time, contract, internship), and sort by recent or relevance.
- 🚀 **In-memory cache** with a 15-minute TTL so repeated identical searches are served from memory.
- 🌐 **Web tester.** A simple browser dashboard served by the backend for trying the API without the mobile app.

## 🏗️ Architecture

```
┌──────────────────────┐   HTTP/JSON   ┌────────────────────────────────┐
│  Flutter app         │ ────────────▶ │  Go REST API (port 8080)       │
│  (mobile/)           │               │  (backend/)                    │
│  search, tracker,    │ ◀──────────── │                                │
│  resume, cover letter│               │  ├─ scrapers/  (8 sources)     │
└──────────────────────┘               │  ├─ resume parsing + matching  │
                                       │  ├─ cache.go  (15 min TTL)     │
┌──────────────────────┐               │  └─ llm.go    (Groq API)       │
│  Web tester          │ ────────────▶ │                                │
│  http://localhost:8080/tester        │                                │
└──────────────────────┘               └────────────────────────────────┘
```

### API endpoints

| Method | Path | Purpose |
|--------|------|---------|
| `GET` | `/api/search` | Search jobs. Query params: `keyword`, `location`, `remote`, `exp`, `type`, `sort` |
| `POST` | `/api/resume/parse` | Extract text and skills from a PDF resume |
| `POST` | `/api/resume/match` | Score jobs against a resume |
| `POST` | `/api/cover-letter` | Generate a cover letter |
| `GET` | `/api/health` | Health check |
| `GET` | `/tester` | Web tester page |

> Handlers live in `backend/main.go`. Run the server from the `backend/` folder so it can find `static/` and `index.html`.

### Repository layout

```
jobradar/
├── backend/             # Go API server
│   ├── main.go          # routes and handlers
│   ├── scrapers/        # one scraper per source, plus job and resume helpers
│   ├── cache.go         # in-memory cache
│   ├── llm.go           # cover letter generation (Groq)
│   ├── static/          # static web assets
│   ├── Dockerfile       # container build
│   └── railway.toml     # Railway deploy config
├── mobile/              # Flutter app
├── web/                 # web build config (index.html, vercel.json)
└── launch_jobradar.ps1  # Windows helper script
```

## 🛠️ Tech stack

| Part | Tech |
|------|------|
| Backend | Go, `github.com/ledongthuc/pdf` for PDF parsing, `sync.RWMutex` map for caching |
| Mobile | Flutter, `http`, `shared_preferences`, `google_fonts`, `file_picker` |
| AI | Groq API |
| Deploy | Docker, Railway config |

## 🚀 Getting started

Clone the repo and run all commands from the repo root. Paths below are relative, so it works from any folder.

```bash
git clone https://github.com/Hardik-Sonawane/jobradar.git
cd jobradar
```

### 1. Run the backend

Requires Go (see `backend/go.mod` for the version).

```bash
cd backend
go mod tidy
export GROQ_API_KEY=your_key_here   # needed for cover letters only
go run .
```

On Windows PowerShell use `$env:GROQ_API_KEY = "your_key_here"` instead of `export`.

The server listens on port `8080` by default. Set `PORT` to change it.

### 2. Run the Flutter app

Requires the Flutter SDK and an emulator or a connected device.

```bash
cd mobile
flutter pub get
flutter run
```

### 3. Or use the web tester

Start the backend, then open <http://localhost:8080/tester> (or <http://localhost:8080> for the static page).

### Docker

```bash
cd backend
docker build -t jobradar .
docker run -p 8080:8080 -e GROQ_API_KEY=your_key_here jobradar
```

> Note: the Dockerfile builds with `golang:1.21-alpine` while `go.mod` declares Go 1.24.1, so the image build may need its base image bumped.

### Windows launcher script

`launch_jobradar.ps1` starts an Android emulator and the backend. It has hard-coded paths (`C:\jobradar\backend` and `C:\jobradar\mobile`) at the top of the file. Edit the `$backendPath` and `$mobilePath` lines to point at where you cloned the repo before running it.
