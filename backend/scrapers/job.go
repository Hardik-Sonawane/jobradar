package scrapers

import (
	"fmt"
	"io"
	"math/rand"
	"net/http"
	"strings"
	"time"
)

// Job represents a single job listing
type Job struct {
	Title         string   `json:"title"`
	Company       string   `json:"company"`
	Location      string   `json:"location"`
	Salary        string   `json:"salary"`
	Experience    string   `json:"experience"`
	Source        string   `json:"source"`
	Link          string   `json:"link"`
	Domain        string   `json:"domain"`
	PostedAt      string   `json:"posted_at"`
	JobType       string   `json:"job_type"`
	Timestamp     int64    `json:"timestamp"` // for sorting
	MatchScore    int      `json:"match_score"`
	MatchedSkills []string `json:"matched_skills,omitempty"`
	MissingSkills []string `json:"missing_skills,omitempty"`
}

var userAgents = []string{
	"Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
	"Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/119.0.0.0 Safari/537.36",
	"Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:109.0) Gecko/20100101 Firefox/121.0",
}

func randomUA() string {
	return userAgents[rand.Intn(len(userAgents))]
}

func FetchPage(url string) (string, error) {
	client := &http.Client{
		Timeout: 15 * time.Second,
	}

	req, err := http.NewRequest("GET", url, nil)
	if err != nil {
		return "", err
	}

	req.Header.Set("User-Agent", randomUA())
	req.Header.Set("Accept", "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8")
	req.Header.Set("Accept-Language", "en-US,en;q=0.5")
	req.Header.Set("Connection", "keep-alive")

	resp, err := client.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()

	if resp.StatusCode != 200 {
		return "", fmt.Errorf("status %d", resp.StatusCode)
	}

	body, err := io.ReadAll(resp.Body)
	if err != nil {
		return "", err
	}

	return string(body), nil
}

// Simple text extractor between two strings
func ExtractBetween(html, start, end string) string {
	startIdx := strings.Index(html, start)
	if startIdx == -1 {
		return ""
	}
	startIdx += len(start)
	endIdx := strings.Index(html[startIdx:], end)
	if endIdx == -1 {
		return ""
	}
	return strings.TrimSpace(html[startIdx : startIdx+endIdx])
}

// Strip HTML tags from a string
func StripTags(html string) string {
	result := strings.Builder{}
	inTag := false
	for _, ch := range html {
		if ch == '<' {
			inTag = true
		} else if ch == '>' {
			inTag = false
		} else if !inTag {
			result.WriteRune(ch)
		}
	}
	return strings.TrimSpace(result.String())
}

// Clean whitespace
func Clean(s string) string {
	s = strings.ReplaceAll(s, "\n", " ")
	s = strings.ReplaceAll(s, "\t", " ")
	for strings.Contains(s, "  ") {
		s = strings.ReplaceAll(s, "  ", " ")
	}
	return strings.TrimSpace(s)
}

// CleanTitle removes common HTML attribute leakage from extracted titles
// e.g. `class="job-internship-name" Corporate Sales Executive` → `Corporate Sales Executive`
func CleanTitle(s string) string {
	s = Clean(s)
	// Remove anything that looks like an HTML attribute value at the start
	if idx := strings.Index(s, `"`); idx != -1 {
		// Find the closing quote
		closing := strings.Index(s[idx+1:], `"`)
		if closing != -1 {
			// Remove everything up to and including the closing quote + space
			after := strings.TrimSpace(s[idx+1+closing+1:])
			if after != "" {
				s = after
			}
		}
	}
	// Remove leftover HTML attribute-like fragments: class=, id=, href= etc
	for _, prefix := range []string{"class=", "id=", "href=", "data-", "aria-"} {
		if strings.HasPrefix(strings.ToLower(s), prefix) {
			if idx := strings.Index(s, " "); idx != -1 {
				s = strings.TrimSpace(s[idx:])
			}
		}
	}
	return strings.TrimSpace(s)
}
