package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"jobradar/scrapers"
	"log"
	"net/http"
	"os"
	"strings"
	"time"
)

// ─── Request / Response Types ──────────────────────────────────────────────

type CoverLetterReq struct {
	JobTitle   string   `json:"job_title"`
	Company    string   `json:"company"`
	SkillSet   []string `json:"skill_set"`
	Experience string   `json:"experience"`
}

type CoverLetterRes struct {
	CoverLetter string `json:"cover_letter"`
}

// ─── Groq API Types ─────────────────────────────────────────────────────────

type groqMessage struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

type groqRequest struct {
	Model       string        `json:"model"`
	Messages    []groqMessage `json:"messages"`
	Temperature float64       `json:"temperature"`
	MaxTokens   int           `json:"max_tokens"`
}

type groqChoice struct {
	Message groqMessage `json:"message"`
}

type groqResponse struct {
	Choices []groqChoice `json:"choices"`
	Error   *struct {
		Message string `json:"message"`
	} `json:"error,omitempty"`
}

// ─── Handler ────────────────────────────────────────────────────────────────

func generateCoverLetterHandler(w http.ResponseWriter, r *http.Request) {
	enableCORS(w)
	if r.Method == "OPTIONS" {
		w.WriteHeader(http.StatusOK)
		return
	}

	var req CoverLetterReq
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "Invalid request body", http.StatusBadRequest)
		return
	}

	coverLetter, err := callGroq(req)
	if err != nil {
		log.Printf("Groq API error: %v", err)
		http.Error(w, "Failed to generate cover letter", http.StatusInternalServerError)
		return
	}

	json.NewEncoder(w).Encode(CoverLetterRes{CoverLetter: coverLetter})
}

// ─── Groq API Call ──────────────────────────────────────────────────────────

func callGroq(req CoverLetterReq) (string, error) {
	apiKey := os.Getenv("GROQ_API_KEY")
	if apiKey == "" {
		return "", fmt.Errorf("GROQ_API_KEY environment variable is not set")
	}

	skillsList := "various technical skills"
	if len(req.SkillSet) > 0 {
		skillsList = strings.Join(req.SkillSet, ", ")
	}

	systemPrompt := `You are an expert career coach and professional cover letter writer. 
Write compelling, personalized cover letters that are concise (3 paragraphs), professional, 
and tailored to the specific job and company. Do not use generic filler phrases. 
Output only the cover letter text — no subject line, no "Here is your cover letter" intro.`

	userPrompt := fmt.Sprintf(`Write a professional cover letter for the following:

Job Title: %s
Company: %s
Relevant Skills: %s
Experience Level: %s

The cover letter should:
1. Open with a strong hook that mentions the role and company specifically
2. Highlight 2-3 of the most relevant skills from the list given
3. Close with a confident call-to-action

Keep it to 3 paragraphs max. Be direct and confident, not sycophantic.`,
		req.JobTitle, req.Company, skillsList, req.Experience)

	payload := groqRequest{
		Model: "llama-3.3-70b-versatile",
		Messages: []groqMessage{
			{Role: "system", Content: systemPrompt},
			{Role: "user", Content: userPrompt},
		},
		Temperature: 0.7,
		MaxTokens:   600,
	}

	body, err := json.Marshal(payload)
	if err != nil {
		return "", fmt.Errorf("marshal error: %w", err)
	}

	httpReq, err := http.NewRequest("POST", "https://api.groq.com/openai/v1/chat/completions", bytes.NewReader(body))
	if err != nil {
		return "", fmt.Errorf("request error: %w", err)
	}
	httpReq.Header.Set("Authorization", "Bearer "+apiKey)
	httpReq.Header.Set("Content-Type", "application/json")

	client := &http.Client{}
	resp, err := client.Do(httpReq)
	if err != nil {
		return "", fmt.Errorf("http error: %w", err)
	}
	defer resp.Body.Close()

	respBytes, err := io.ReadAll(resp.Body)
	if err != nil {
		return "", fmt.Errorf("read error: %w", err)
	}

	var groqResp groqResponse
	if err := json.Unmarshal(respBytes, &groqResp); err != nil {
		return "", fmt.Errorf("unmarshal error: %w. Body: %s", err, string(respBytes))
	}

	if groqResp.Error != nil {
		return "", fmt.Errorf("groq error: %s", groqResp.Error.Message)
	}

	if len(groqResp.Choices) == 0 {
		return "", fmt.Errorf("no choices in groq response: %s", string(respBytes))
	}

	return strings.TrimSpace(groqResp.Choices[0].Message.Content), nil
}

// ─── AI Resume-Job Scoring ───────────────────────────────────────────────────

type AIScoreResult struct {
	Score     int    `json:"score"`     // 0-100
	Reasoning string `json:"reasoning"` // 1-liner explanation
}

// AIScoreJob uses Groq Llama to semantically match a job against a candidate profile.
// Returns a score 0-100 and a short reason. Falls back to 0 on error.
func AIScoreJob(jobTitle, company, jobDesc string, profile *scrapers.CandidateProfile) AIScoreResult {
	apiKey := os.Getenv("GROQ_API_KEY")
	if apiKey == "" {
		return AIScoreResult{Score: 0, Reasoning: "GROQ_API_KEY not set"}
	}

	skills := strings.Join(profile.Skills, ", ")
	if skills == "" {
		skills = "Not specified"
	}
	titles := strings.Join(profile.JobTitles, ", ")

	userPrompt := fmt.Sprintf(`You are a career matching AI. Score how well this candidate matches the job.

CANDIDATE PROFILE:
- Skills: %s
- Past Roles: %s
- Education: %s
- Experience: %d years
- Summary: %s

JOB:
- Title: %s
- Company: %s

Respond ONLY with a JSON object in this exact format (no markdown, no extra text):
{"score": <number 0-100>, "reasoning": "<one sentence explanation>"}

Score 90-100 = excellent match, 70-89 = good match, 50-69 = partial match, 0-49 = poor match.`,
		skills, titles, profile.Education, profile.YearsExp,
		truncate(profile.Summary, 300),
		jobTitle, company)

	payload := groqRequest{
		Model: "llama-3.3-70b-versatile",
		Messages: []groqMessage{
			{Role: "user", Content: userPrompt},
		},
		Temperature: 0.2, // Low temp for consistent JSON output
		MaxTokens:   80,
	}

	body, _ := json.Marshal(payload)
	httpReq, err := http.NewRequest("POST", "https://api.groq.com/openai/v1/chat/completions", bytes.NewReader(body))
	if err != nil {
		return AIScoreResult{}
	}
	httpReq.Header.Set("Authorization", "Bearer "+apiKey)
	httpReq.Header.Set("Content-Type", "application/json")

	client := &http.Client{Timeout: 10 * time.Second}
	resp, err := client.Do(httpReq)
	if err != nil {
		return AIScoreResult{}
	}
	defer resp.Body.Close()

	respBytes, _ := io.ReadAll(resp.Body)
	var groqResp groqResponse
	if err := json.Unmarshal(respBytes, &groqResp); err != nil || len(groqResp.Choices) == 0 {
		return AIScoreResult{}
	}

	raw := strings.TrimSpace(groqResp.Choices[0].Message.Content)
	// Parse JSON from the response
	var result AIScoreResult
	if err := json.Unmarshal([]byte(raw), &result); err != nil {
		// Try to extract just from the string if it has json embedded
		start := strings.Index(raw, "{")
		end := strings.LastIndex(raw, "}")
		if start != -1 && end > start {
			json.Unmarshal([]byte(raw[start:end+1]), &result)
		}
	}

	if result.Score > 100 {
		result.Score = 100
	}
	return result
}

func truncate(s string, n int) string {
	if len(s) <= n {
		return s
	}
	return s[:n] + "…"
}
