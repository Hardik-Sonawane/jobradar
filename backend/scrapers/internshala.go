package scrapers

import (
	"fmt"
	"strings"
)

func ScrapeInternshala(keyword, location string) ([]Job, error) {
	var jobs []Job

	keySlug := strings.ToLower(strings.ReplaceAll(keyword, " ", "-"))
	locSlug := strings.ToLower(strings.ReplaceAll(location, " ", "-"))
	url := fmt.Sprintf("https://internshala.com/jobs/%s-jobs-in-%s", keySlug, locSlug)

	html, err := FetchPage(url)
	if err != nil {
		return jobs, fmt.Errorf("internshala fetch: %w", err)
	}

	// Parse job listings by finding individual_internship sections
	sections := strings.Split(html, "individual_internship")
	if len(sections) < 2 {
		// Try alternate structure
		sections = strings.Split(html, "internship_meta")
	}

	for i, section := range sections {
		if i == 0 {
			continue
		}
		if len(jobs) >= 15 {
			break
		}

		// Extract title — try multiple selectors in order of specificity
		title := ""
		// Pattern 1: job-title class (jobs page)
		if t := ExtractBetween(section, `class="job-title">`, "<"); t != "" {
			title = CleanTitle(StripTags(t))
		}
		// Pattern 2: profile link text (internships page)
		if title == "" {
			if t := ExtractBetween(section, `class="profile">`, "<"); t != "" {
				title = CleanTitle(StripTags(t))
			}
		}
		// Pattern 3: title anchor text inside h3
		if title == "" {
			if t := ExtractBetween(section, `<h3 class=`, `</h3>`); t != "" {
				// Strip the class attribute part and get only the anchor text
				if inner := ExtractBetween(t, ">", "<"); inner != "" {
					title = CleanTitle(inner)
				}
			}
		}
		// Pattern 4: generic anchor inside heading
		if title == "" {
			if t := ExtractBetween(section, `<a title="`, `"`); t != "" {
				title = CleanTitle(t)
			}
		}

		if title == "" || len(title) > 100 {
			continue
		}

		// Extract company
		company := ""
		if c := ExtractBetween(section, `company_name">`, "<"); c != "" {
			company = StripTags(c)
		} else if c := ExtractBetween(section, `company-name">`, "<"); c != "" {
			company = StripTags(c)
		}

		// Extract stipend/salary
		salary := "Not disclosed"
		if s := ExtractBetween(section, `stipend_heading">`, "</"); s != "" {
			salary = Clean(StripTags(s))
		} else if s := ExtractBetween(section, `salary">`, "<"); s != "" {
			salary = Clean(StripTags(s))
		}

		// Extract link
		link := url
		if l := ExtractBetween(section, `href="/jobs/detail/`, `"`); l != "" {
			link = "https://internshala.com/jobs/detail/" + l
		}

		if title != "" {
			jobs = append(jobs, Job{
				Title:      Clean(title),
				Company:    Clean(company),
				Location:   location,
				Salary:     salary,
				Experience: "Fresher",
				Source:     "Internshala",
				Link:       link,
				Domain:     "Tech/Management",
			})
		}
	}

	return jobs, nil
}
