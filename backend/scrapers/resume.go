package scrapers

import (
	"bytes"
	"regexp"
	"sort"
	"strings"

	"github.com/ledongthuc/pdf"
)

// ─── Skill Dictionary ────────────────────────────────────────────────────────

var skillDictionary = map[string]bool{
	// Languages
	"python": true, "java": true, "javascript": true, "typescript": true,
	"golang": true, "go": true, "c++": true, "c#": true, "c": true,
	"ruby": true, "rust": true, "swift": true, "kotlin": true, "scala": true,
	"php": true, "r": true, "matlab": true, "perl": true, "bash": true, "shell": true,

	// Web / Frontend
	"react": true, "react.js": true, "angular": true, "vue": true, "vue.js": true,
	"next.js": true, "nuxt": true, "svelte": true, "html": true, "css": true,
	"sass": true, "tailwind": true, "bootstrap": true, "webpack": true,
	"graphql": true, "rest": true, "restful": true, "websocket": true,

	// Mobile
	"flutter": true, "dart": true, "react native": true, "android": true,
	"ios": true, "xcode": true, "swiftui": true, "jetpack compose": true,

	// Backend / API
	"node.js": true, "nodejs": true, "express": true, "fastapi": true,
	"django": true, "flask": true, "spring": true, "spring boot": true,
	"gin": true, "fiber": true, "laravel": true, "rails": true, "asp.net": true,

	// Databases
	"sql": true, "nosql": true, "mongodb": true, "postgresql": true, "postgres": true,
	"mysql": true, "sqlite": true, "redis": true, "cassandra": true, "dynamodb": true,
	"elasticsearch": true, "firebase": true, "supabase": true,

	// Cloud & DevOps
	"aws": true, "gcp": true, "azure": true, "docker": true, "kubernetes": true,
	"k8s": true, "terraform": true, "ansible": true, "jenkins": true,
	"github actions": true, "ci/cd": true, "linux": true, "nginx": true,

	// AI / ML / Data
	"machine learning": true, "deep learning": true, "nlp": true, "llm": true,
	"generative ai": true, "genai": true, "ai": true, "computer vision": true,
	"tensorflow": true, "pytorch": true, "scikit-learn": true, "pandas": true,
	"numpy": true, "keras": true, "transformers": true, "langchain": true,
	"openai": true, "hugging face": true, "data science": true, "data analysis": true,
	"powerbi": true, "tableau": true, "excel": true, "statistics": true, "spark": true,
	"hadoop": true, "etl": true, "data engineering": true, "data pipeline": true,

	// Business / Management
	"business analyst": true, "product manager": true, "project manager": true,
	"agile": true, "scrum": true, "jira": true, "confluence": true, "kanban": true,
	"stakeholder": true, "requirements": true, "brd": true, "frd": true,
	"wireframe": true, "figma": true, "ux": true, "ui": true,

	// Finance / Domain
	"finance": true, "fintech": true, "accounting": true, "banking": true,
	"investment": true, "payroll": true, "sap": true, "erp": true,

	// Testing
	"selenium": true, "cypress": true, "pytest": true, "junit": true,
	"unit testing": true, "integration testing": true, "qa": true, "testing": true,

	// Security
	"cybersecurity": true, "penetration testing": true, "vapt": true,
	"owasp": true, "siem": true, "network security": true,
}

// ─── Candidate Profile ───────────────────────────────────────────────────────

type CandidateProfile struct {
	Skills    []string `json:"skills"`
	RawText   string   `json:"raw_text"`
	YearsExp  int      `json:"years_exp"`
	Education string   `json:"education"`
	JobTitles []string `json:"job_titles"`
	Summary   string   `json:"summary"`
}

var degreePatterns = []string{
	"b.tech", "btech", "b.e", "bachelor of engineering", "bachelor of technology",
	"m.tech", "mtech", "master of technology", "mba", "master of business",
	"bca", "mca", "b.sc", "bsc", "m.sc", "msc", "phd", "b.com", "bcom",
}

var commonTitles = []string{
	"software engineer", "software developer", "full stack developer",
	"frontend developer", "backend developer", "data scientist", "data analyst",
	"ml engineer", "devops engineer", "cloud engineer", "product manager",
	"business analyst", "mobile developer", "android developer", "ios developer",
	"qa engineer", "test engineer", "cybersecurity analyst", "ui/ux designer",
}

var expPattern = regexp.MustCompile(`(\d+)\+?\s*(?:years?|yrs?)\s+(?:of\s+)?(?:experience|exp)`)

// ─── ExtractCandidateProfile ─────────────────────────────────────────────────

func ExtractCandidateProfile(content []byte) (*CandidateProfile, error) {
	reader, err := pdf.NewReader(bytes.NewReader(content), int64(len(content)))
	if err != nil {
		return nil, err
	}

	b, err := reader.GetPlainText()
	if err != nil {
		return nil, err
	}

	var buf bytes.Buffer
	buf.ReadFrom(b)
	rawText := buf.String()
	text := strings.ToLower(rawText)

	profile := &CandidateProfile{
		RawText: rawText,
	}

	// ── Extract Skills ──
	seen := make(map[string]bool)
	// Multi-word first
	for skill := range skillDictionary {
		if strings.Contains(skill, " ") && strings.Contains(text, skill) && !seen[skill] {
			seen[skill] = true
			profile.Skills = append(profile.Skills, skill)
		}
	}
	// Single words (only alphanumeric tokens)
	tokens := strings.FieldsFunc(text, func(r rune) bool {
		return !((r >= 'a' && r <= 'z') || (r >= '0' && r <= '9') || r == '+' || r == '#' || r == '.')
	})
	for _, t := range tokens {
		if skillDictionary[t] && !seen[t] {
			seen[t] = true
			profile.Skills = append(profile.Skills, t)
		}
	}
	sort.Strings(profile.Skills)

	// ── Extract Years of Experience ──
	matches := expPattern.FindStringSubmatch(text)
	if len(matches) >= 2 {
		for _, ch := range matches[1] {
			profile.YearsExp = profile.YearsExp*10 + int(ch-'0')
		}
	}

	// ── Extract Education ──
	for _, deg := range degreePatterns {
		if strings.Contains(text, deg) {
			profile.Education = strings.ToUpper(deg)
			break
		}
	}

	// ── Extract Job Titles Mentioned ──
	for _, title := range commonTitles {
		if strings.Contains(text, title) {
			profile.JobTitles = append(profile.JobTitles, strings.Title(title))
		}
	}

	// ── Generate Summary snippet ──
	lines := strings.Split(rawText, "\n")
	summaryLines := []string{}
	for _, l := range lines {
		l = strings.TrimSpace(l)
		if len(l) > 40 && len(l) < 300 {
			summaryLines = append(summaryLines, l)
		}
		if len(summaryLines) >= 5 {
			break
		}
	}
	profile.Summary = strings.Join(summaryLines, " ")

	return profile, nil
}

// ─── Legacy Compatibility ─────────────────────────────────────────────────────

// ExtractKeywordsFromPDF is kept for backward compatibility with existing handlers.
func ExtractKeywordsFromPDF(content []byte) ([]string, error) {
	profile, err := ExtractCandidateProfile(content)
	if err != nil {
		return nil, err
	}
	return profile.Skills, nil
}

// ScoreJob does a fast keyword-match score (used as initial filter before AI scoring).
func ScoreJob(job *Job, keywords []string) {
	if len(keywords) == 0 {
		return
	}

	text := strings.ToLower(
		job.Title + " " + job.Domain + " " + job.Experience + " " + job.Company,
	)

	var matched []string
	var missing []string

	for _, k := range keywords {
		if strings.Contains(text, k) {
			matched = append(matched, k)
		} else {
			missing = append(missing, k)
		}
	}

	score := 0
	if len(keywords) > 0 {
		score = (len(matched) * 100) / len(keywords)
	}
	if score > 100 {
		score = 100
	}

	job.MatchScore = score
	job.MatchedSkills = matched
	job.MissingSkills = missing
}
