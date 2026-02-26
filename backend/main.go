package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"sort"
	"strings"
	"sync"
	"time"

	"jobradar/scrapers"
)

type SearchResponse struct {
	Jobs     []scrapers.Job `json:"jobs"`
	Total    int            `json:"total"`
	Errors   []string       `json:"errors"`
	Keyword  string         `json:"keyword"`
	Location string         `json:"location"`
	Duration string         `json:"duration"`
}

func enableCORS(w http.ResponseWriter) {
	w.Header().Set("Access-Control-Allow-Origin", "*")
	w.Header().Set("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
	w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
	w.Header().Set("Content-Type", "application/json")
}

func searchHandler(w http.ResponseWriter, r *http.Request) {
	enableCORS(w)
	if r.Method == "OPTIONS" {
		w.WriteHeader(http.StatusOK)
		return
	}

	start := time.Now()

	keyword := r.URL.Query().Get("keyword")
	location := r.URL.Query().Get("location")
	if keyword == "" {
		keyword = "business analyst"
	}
	if location == "" {
		location = "pune"
	}

	log.Printf("Searching: keyword=%s location=%s", keyword, location)

	// Check Cache
	remoteOnly := r.URL.Query().Get("remote") == "true"
	expLevel := strings.ToLower(r.URL.Query().Get("exp"))
	jobType := strings.ToLower(r.URL.Query().Get("type"))
	sortBy := strings.ToLower(r.URL.Query().Get("sort"))

	cacheKey := fmt.Sprintf("search:%s:%s:rem=%v:exp=%s:type=%s:sort=%s", keyword, location, remoteOnly, expLevel, jobType, sortBy)
	if cachedData, found := GetCache(cacheKey); found {
		log.Println("Serving from fast in-memory cache")
		w.Header().Set("X-Cache", "HIT")
		w.Write(cachedData)
		return
	}
	w.Header().Set("X-Cache", "MISS")

	// Run all scrapers concurrently using goroutines
	type result struct {
		jobs []scrapers.Job
		err  error
		name string
	}

	scraperFuncs := []struct {
		name string
		fn   func(string, string) ([]scrapers.Job, error)
	}{
		{"Internshala", scrapers.ScrapeInternshala},
		{"TimesJobs", scrapers.ScrapeTimesjobs},
		{"Shine", scrapers.ScrapeShine},
		{"Greenhouse", scrapers.ScrapeGreenhouse},
		{"Lever", scrapers.ScrapeLever},
		{"Workday", scrapers.ScrapeWorkday},
		{"PuneCompanies", scrapers.ScrapePuneCompanies},
		{"Arbeitnow", scrapers.ScrapeArbeitnow},
		{"Jobicy", scrapers.ScrapeJobicy},
	}

	resultCh := make(chan result, len(scraperFuncs))
	var wg sync.WaitGroup

	for _, s := range scraperFuncs {
		wg.Add(1)
		go func(name string, fn func(string, string) ([]scrapers.Job, error)) {
			defer wg.Done()
			jobs, err := fn(keyword, location)
			resultCh <- result{jobs: jobs, err: err, name: name}
		}(s.name, s.fn)
	}

	wg.Wait()
	close(resultCh)

	var allJobs []scrapers.Job
	var errors []string

	for r := range resultCh {
		if r.err != nil {
			errors = append(errors, fmt.Sprintf("%s: %s", r.name, r.err.Error()))
		} else {
			allJobs = append(allJobs, r.jobs...)
		}
	}

	// Deduplicate
	seen := make(map[string]bool)
	var uniqueJobs []scrapers.Job
	for _, job := range allJobs {
		key := job.Title + "|" + job.Company
		if !seen[key] {
			seen[key] = true
			uniqueJobs = append(uniqueJobs, job)
		}
	}

	// Apply filters
	var finalJobs []scrapers.Job
	for _, job := range uniqueJobs {
		if remoteOnly {
			loc := strings.ToLower(job.Location)
			if !strings.Contains(loc, "remote") && !strings.Contains(loc, "anywhere") && job.Source != "Arbeitnow" && job.Source != "Jobicy" {
				continue
			}
		}

		if expLevel != "" && expLevel != "any" {
			jobExp := strings.ToLower(job.Experience)
			if expLevel == "fresher" && !strings.Contains(jobExp, "fresher") && !strings.Contains(jobExp, "0 ") && !strings.Contains(jobExp, "0-") {
				continue
			} else if expLevel == "senior" && !strings.Contains(jobExp, "senior") && !strings.Contains(jobExp, "lead") && !strings.Contains(jobExp, "5+") && !strings.Contains(jobExp, "manager") {
				continue
			}
		}

		if jobType != "" && jobType != "any" {
			jobT := strings.ToLower(job.JobType)
			jobTit := strings.ToLower(job.Title)
			if jobType == "internship" && !strings.Contains(jobT, "intern") && !strings.Contains(jobTit, "intern") {
				continue
			} else if jobType == "contract" && !strings.Contains(jobT, "contract") && !strings.Contains(jobTit, "contract") {
				continue
			}
		}

		finalJobs = append(finalJobs, job)
	}

	if sortBy == "recent" {
		sort.Slice(finalJobs, func(i, j int) bool {
			return finalJobs[i].Timestamp > finalJobs[j].Timestamp
		})
	}

	resp := SearchResponse{
		Jobs:     finalJobs,
		Total:    len(finalJobs),
		Errors:   errors,
		Keyword:  keyword,
		Location: location,
		Duration: time.Since(start).String(),
	}

	log.Printf("Done: %d jobs in %s", len(uniqueJobs), time.Since(start))
	respBytes, _ := json.Marshal(resp)
	SetCache(cacheKey, respBytes, 15*time.Minute)
	w.Write(respBytes)
}

func healthHandler(w http.ResponseWriter, r *http.Request) {
	enableCORS(w)
	json.NewEncoder(w).Encode(map[string]string{"status": "ok", "service": "JobRadar API"})
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	http.HandleFunc("/api/search", searchHandler)
	http.HandleFunc("/api/resume/parse", parseResumeHandler)
	http.HandleFunc("/api/resume/match", matchResumeHandler)
	http.HandleFunc("/api/cover-letter", generateCoverLetterHandler)
	http.HandleFunc("/api/health", healthHandler)
	http.Handle("/", http.FileServer(http.Dir("static")))
	http.HandleFunc("/tester", func(w http.ResponseWriter, r *http.Request) {
		http.ServeFile(w, r, "index.html")
	})

	fmt.Printf("🚀 JobRadar API running on http://localhost:%s\n", port)
	log.Fatal(http.ListenAndServe(":"+port, nil))
}

func parseResumeHandler(w http.ResponseWriter, r *http.Request) {
	enableCORS(w)
	if r.Method == "OPTIONS" {
		w.WriteHeader(http.StatusOK)
		return
	}

	file, _, err := r.FormFile("resume")
	if err != nil {
		http.Error(w, "Failed to get resume file", http.StatusBadRequest)
		return
	}
	defer file.Close()

	buf := new(bytes.Buffer)
	buf.ReadFrom(file)

	keywords, err := scrapers.ExtractKeywordsFromPDF(buf.Bytes())
	if err != nil {
		http.Error(w, "Failed to parse PDF", http.StatusInternalServerError)
		return
	}

	json.NewEncoder(w).Encode(map[string]interface{}{
		"keywords": keywords,
	})
}

// ResumeMatchResponse extends SearchResponse with candidate profile info
type ResumeMatchResponse struct {
	Jobs     []scrapers.Job             `json:"jobs"`
	Total    int                        `json:"total"`
	Errors   []string                   `json:"errors"`
	Keyword  string                     `json:"keyword"`
	Location string                     `json:"location"`
	Duration string                     `json:"duration"`
	Profile  *scrapers.CandidateProfile `json:"profile"`
	AIScored bool                       `json:"ai_scored"`
}

func matchResumeHandler(w http.ResponseWriter, r *http.Request) {
	enableCORS(w)
	if r.Method == "OPTIONS" {
		w.WriteHeader(http.StatusOK)
		return
	}

	start := time.Now()
	location := r.URL.Query().Get("location")
	if location == "" {
		location = "pune"
	}
	remoteOnly := r.URL.Query().Get("remote") == "true"
	expLevel := strings.ToLower(r.URL.Query().Get("exp"))
	jobType := strings.ToLower(r.URL.Query().Get("type"))
	useAI := r.URL.Query().Get("ai") != "false" // AI scoring on by default

	file, _, err := r.FormFile("resume")
	if err != nil {
		http.Error(w, "Failed to get resume file", http.StatusBadRequest)
		return
	}
	defer file.Close()

	buf := new(bytes.Buffer)
	buf.ReadFrom(file)

	// ── Step 1: Extract full candidate profile ──
	profile, err := scrapers.ExtractCandidateProfile(buf.Bytes())
	if err != nil {
		http.Error(w, "Failed to parse resume PDF", http.StatusInternalServerError)
		return
	}

	// ── Step 2: Build smart search keyword from skills + titles ──
	searchKeyword := "software engineer"
	if len(profile.JobTitles) > 0 {
		searchKeyword = profile.JobTitles[0]
	} else if len(profile.Skills) > 0 {
		// Use top 2 skills as keyword
		kw := profile.Skills
		if len(kw) > 2 {
			kw = kw[:2]
		}
		searchKeyword = strings.Join(kw, " ")
	}

	log.Printf("AI Resume Match: keyword=%q location=%s skills=%d titles=%v",
		searchKeyword, location, len(profile.Skills), profile.JobTitles)

	// ── Step 3: Scrape all job sources concurrently ──
	type result struct {
		jobs []scrapers.Job
		err  error
		name string
	}

	scraperFuncs := []struct {
		name string
		fn   func(string, string) ([]scrapers.Job, error)
	}{
		{"Internshala", scrapers.ScrapeInternshala},
		{"TimesJobs", scrapers.ScrapeTimesjobs},
		{"Shine", scrapers.ScrapeShine},
		{"Greenhouse", scrapers.ScrapeGreenhouse},
		{"Lever", scrapers.ScrapeLever},
		{"Workday", scrapers.ScrapeWorkday},
		{"PuneCompanies", scrapers.ScrapePuneCompanies},
		{"Arbeitnow", scrapers.ScrapeArbeitnow},
		{"Jobicy", scrapers.ScrapeJobicy},
	}

	resultCh := make(chan result, len(scraperFuncs))
	var wg sync.WaitGroup

	for _, s := range scraperFuncs {
		wg.Add(1)
		go func(name string, fn func(string, string) ([]scrapers.Job, error)) {
			defer wg.Done()
			jobs, err := fn(searchKeyword, location)
			resultCh <- result{jobs: jobs, err: err, name: name}
		}(s.name, s.fn)
	}

	wg.Wait()
	close(resultCh)

	// ── Step 4: Collect + deduplicate + filter ──
	var allJobs []scrapers.Job
	var errors []string

	for res := range resultCh {
		if res.err != nil {
			errors = append(errors, fmt.Sprintf("%s: %s", res.name, res.err.Error()))
		} else {
			allJobs = append(allJobs, res.jobs...)
		}
	}

	seen := make(map[string]bool)
	var uniqueJobs []scrapers.Job
	for _, job := range allJobs {
		key := job.Title + "|" + job.Company
		if !seen[key] {
			if remoteOnly {
				loc := strings.ToLower(job.Location)
				if !strings.Contains(loc, "remote") && !strings.Contains(loc, "anywhere") &&
					job.Source != "Arbeitnow" && job.Source != "Jobicy" {
					continue
				}
			}
			if expLevel != "" && expLevel != "any" {
				jobExp := strings.ToLower(job.Experience)
				if expLevel == "fresher" && !strings.Contains(jobExp, "fresher") &&
					!strings.Contains(jobExp, "0 ") && !strings.Contains(jobExp, "0-") {
					continue
				} else if expLevel == "senior" && !strings.Contains(jobExp, "senior") &&
					!strings.Contains(jobExp, "lead") && !strings.Contains(jobExp, "5+") {
					continue
				}
			}
			if jobType != "" && jobType != "any" {
				jobT := strings.ToLower(job.JobType)
				jobTit := strings.ToLower(job.Title)
				if jobType == "internship" && !strings.Contains(jobT, "intern") && !strings.Contains(jobTit, "intern") {
					continue
				}
			}

			seen[key] = true
			// Initial keyword-based score for quick filtering
			scrapers.ScoreJob(&job, profile.Skills)
			uniqueJobs = append(uniqueJobs, job)
		}
	}

	// Sort by keyword score first
	sort.Slice(uniqueJobs, func(i, j int) bool {
		return uniqueJobs[i].MatchScore > uniqueJobs[j].MatchScore
	})

	// ── Step 5: AI Scoring on top results ──
	aiScored := false
	if useAI && len(uniqueJobs) > 0 && len(profile.Skills) > 0 {
		aiScored = true
		// Score top 25 jobs via Groq in parallel (worker pool of 5)
		topN := 25
		if len(uniqueJobs) < topN {
			topN = len(uniqueJobs)
		}

		type aiResult struct {
			idx    int
			result AIScoreResult
		}

		aiCh := make(chan aiResult, topN)
		sem := make(chan struct{}, 5) // max 5 concurrent Groq calls
		var aiWg sync.WaitGroup

		for i := 0; i < topN; i++ {
			aiWg.Add(1)
			go func(idx int, job scrapers.Job) {
				defer aiWg.Done()
				sem <- struct{}{}
				defer func() { <-sem }()
				score := AIScoreJob(job.Title, job.Company, job.Domain, profile)
				aiCh <- aiResult{idx: idx, result: score}
			}(i, uniqueJobs[i])
		}

		aiWg.Wait()
		close(aiCh)

		for ar := range aiCh {
			if ar.result.Score > 0 {
				uniqueJobs[ar.idx].MatchScore = ar.result.Score
				if ar.result.Reasoning != "" {
					uniqueJobs[ar.idx].Domain = ar.result.Reasoning
				}
			}
		}

		// Re-sort after AI scoring
		sort.Slice(uniqueJobs, func(i, j int) bool {
			return uniqueJobs[i].MatchScore > uniqueJobs[j].MatchScore
		})

		log.Printf("AI scored %d jobs in %s", topN, time.Since(start))
	}

	resp := ResumeMatchResponse{
		Jobs:     uniqueJobs,
		Total:    len(uniqueJobs),
		Errors:   errors,
		Keyword:  searchKeyword,
		Location: location,
		Duration: time.Since(start).String(),
		Profile:  profile,
		AIScored: aiScored,
	}

	log.Printf("Resume Match Done: %d jobs (%v AI scored) in %s",
		len(uniqueJobs), aiScored, time.Since(start))
	json.NewEncoder(w).Encode(resp)
}
