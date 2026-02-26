package scrapers

import (
	"encoding/json"
	"fmt"
	"net/http"
	"strings"
	"time"
)

// --- TIMESJOBS ---
func ScrapeTimesjobs(keyword, location string) ([]Job, error) {
	var jobs []Job

	url := fmt.Sprintf("https://www.timesjobs.com/candidate/job-search.html?searchType=personalizedSearch&from=submit&txtKeywords=%s&txtLocation=%s&cboWorkExp1=0&cboWorkExp2=1",
		strings.ReplaceAll(keyword, " ", "+"),
		strings.ReplaceAll(location, " ", "+"),
	)

	html, err := FetchPage(url)
	if err != nil {
		return jobs, fmt.Errorf("timesjobs fetch: %w", err)
	}

	sections := strings.Split(html, "job-bx wt-borderis")
	if len(sections) < 2 {
		sections = strings.Split(html, `clearfix job-bx`)
	}

	for i, section := range sections {
		if i == 0 {
			continue
		}
		if len(jobs) >= 15 {
			break
		}

		title := ""
		if t := ExtractBetween(section, `<h2`, `</h2>`); t != "" {
			title = StripTags(t)
		}

		company := ""
		if c := ExtractBetween(section, `joblist-comp-name">`, "<"); c != "" {
			company = Clean(StripTags(c))
		}

		link := "https://www.timesjobs.com"
		if l := ExtractBetween(section, `href="`, `"`); l != "" && strings.Contains(l, "timesjobs") {
			link = l
		}

		skills := ""
		if s := ExtractBetween(section, `srp-skills">`, "</"); s != "" {
			skills = Clean(StripTags(s))
		}

		if title != "" && len(title) < 120 {
			jobs = append(jobs, Job{
				Title:      Clean(title),
				Company:    company,
				Location:   location,
				Salary:     "Not disclosed",
				Experience: "0-1 Years",
				Source:     "TimesJobs",
				Link:       link,
				Domain:     skills,
			})
		}
	}

	return jobs, nil
}

// --- SHINE ---
func ScrapeShine(keyword, location string) ([]Job, error) {
	var jobs []Job

	keySlug := strings.ToLower(strings.ReplaceAll(keyword, " ", "-"))
	locSlug := strings.ToLower(strings.ReplaceAll(location, " ", "-"))
	url := fmt.Sprintf("https://www.shine.com/job-search/%s-jobs-in-%s/", keySlug, locSlug)

	html, err := FetchPage(url)
	if err != nil {
		return jobs, fmt.Errorf("shine fetch: %w", err)
	}

	sections := strings.Split(html, `job-card`)
	for i, section := range sections {
		if i == 0 {
			continue
		}
		if len(jobs) >= 15 {
			break
		}

		title := ""
		if t := ExtractBetween(section, `<h2`, `</h2>`); t != "" {
			title = StripTags(t)
		} else if t := ExtractBetween(section, `title">`, "<"); t != "" {
			title = StripTags(t)
		}

		company := ""
		if c := ExtractBetween(section, `compName">`, "<"); c != "" {
			company = Clean(StripTags(c))
		}

		salary := "Not disclosed"
		if s := ExtractBetween(section, `salary">`, "<"); s != "" {
			salary = Clean(StripTags(s))
		}

		link := url
		if l := ExtractBetween(section, `href="`, `"`); l != "" {
			if !strings.HasPrefix(l, "http") {
				l = "https://www.shine.com" + l
			}
			link = l
		}

		if title != "" && len(title) < 120 {
			jobs = append(jobs, Job{
				Title:      Clean(title),
				Company:    company,
				Location:   location,
				Salary:     salary,
				Experience: "Fresher",
				Source:     "Shine.com",
				Link:       link,
				Domain:     "Tech/Management",
			})
		}
	}

	return jobs, nil
}

// --- GREENHOUSE ---
var greenhouseCompanies = []string{
	"persistent-systems", "cummins", "thoughtworks", "zensar",
	"barclays", "deutsche-bank", "mercedes-benz", "redhat",
	"razorpay", "browserstack", "postman", "hasura",
	"freshworks", "chargebee", "clevertap", "springworks",
}

func ScrapeGreenhouse(keyword, _ string) ([]Job, error) {
	var jobs []Job
	keyLower := strings.ToLower(keyword)

	for _, company := range greenhouseCompanies {
		url := fmt.Sprintf("https://boards.greenhouse.io/%s", company)
		html, err := FetchPage(url)
		if err != nil {
			continue
		}

		sections := strings.Split(html, `class="opening"`)
		for i, section := range sections {
			if i == 0 {
				continue
			}

			title := ""
			if t := ExtractBetween(section, `<a`, `</a>`); t != "" {
				title = StripTags(t)
			}

			if title == "" || len(title) > 120 {
				continue
			}

			titleLower := strings.ToLower(title)
			words := strings.Fields(keyLower)
			match := false
			for _, w := range words {
				if len(w) > 2 && strings.Contains(titleLower, w) {
					match = true
					break
				}
			}
			if !match {
				continue
			}

			link := fmt.Sprintf("https://boards.greenhouse.io/%s", company)
			if l := ExtractBetween(section, `href="`, `"`); l != "" {
				if !strings.HasPrefix(l, "http") {
					link = "https://boards.greenhouse.io" + l
				} else {
					link = l
				}
			}

			jobs = append(jobs, Job{
				Title:      Clean(title),
				Company:    strings.ReplaceAll(strings.Title(company), "-", " "),
				Location:   "Remote / Various",
				Salary:     "Not disclosed",
				Experience: "Fresher",
				Source:     "Greenhouse (Direct)",
				Link:       link,
				Domain:     "Tech",
			})
		}
	}

	return jobs, nil
}

// --- LEVER ---
var leverCompanies = []string{
	"razorpay", "zepto", "meesho", "groww", "slice",
	"browserstack", "setu", "fi", "niyo", "jupiter",
	"khatabook", "kredivo", "open-financial-technologies",
}

func ScrapeLever(keyword, _ string) ([]Job, error) {
	var jobs []Job
	keyLower := strings.ToLower(keyword)

	for _, company := range leverCompanies {
		url := fmt.Sprintf("https://jobs.lever.co/%s", company)
		html, err := FetchPage(url)
		if err != nil {
			continue
		}

		sections := strings.Split(html, `class="posting"`)
		for i, section := range sections {
			if i == 0 {
				continue
			}

			title := ""
			if t := ExtractBetween(section, `posting-name">`, "<"); t != "" {
				title = StripTags(t)
			} else if t := ExtractBetween(section, `<h5>`, `</h5>`); t != "" {
				title = StripTags(t)
			}

			if title == "" || len(title) > 120 {
				continue
			}

			titleLower := strings.ToLower(title)
			words := strings.Fields(keyLower)
			match := false
			for _, w := range words {
				if len(w) > 2 && strings.Contains(titleLower, w) {
					match = true
					break
				}
			}
			if !match {
				continue
			}

			loc := "Remote / Various"
			if l := ExtractBetween(section, `posting-location">`, "<"); l != "" {
				loc = Clean(StripTags(l))
			}

			link := fmt.Sprintf("https://jobs.lever.co/%s", company)
			if l := ExtractBetween(section, `href="`, `"`); l != "" {
				link = l
			}

			jobs = append(jobs, Job{
				Title:      Clean(title),
				Company:    strings.Title(company),
				Location:   loc,
				Salary:     "Not disclosed",
				Experience: "Fresher",
				Source:     "Lever (Direct)",
				Link:       link,
				Domain:     "Tech/FinTech",
			})
		}
	}

	return jobs, nil
}

// --- WORKDAY ---
type workdayJob struct {
	Title    string `json:"title"`
	Location string `json:"locationsText"`
	ID       string `json:"id"`
}

type workdayResp struct {
	JobPostings []workdayJob `json:"jobPostings"`
}

var workdayTenants = []struct {
	company string
	tenant  string
}{
	{"TCS", "tata"},
	{"Wipro", "wipro"},
	{"Infosys", "infosys"},
	{"Capgemini", "capgemini"},
}

func ScrapeWorkday(keyword, _ string) ([]Job, error) {
	var jobs []Job

	for _, t := range workdayTenants {
		url := fmt.Sprintf("https://%s.wd3.myworkdayjobs.com/wday/cxs/%s/External/jobs", t.tenant, t.tenant)

		payload := fmt.Sprintf(`{"appliedFacets":{},"limit":15,"offset":0,"searchText":"%s"}`, keyword)

		client := &http.Client{Timeout: 10 * time.Second}
		req, _ := http.NewRequest("POST", url, strings.NewReader(payload))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("User-Agent", randomUA())

		resp, err := client.Do(req)
		if err != nil {
			continue
		}
		defer resp.Body.Close()

		var result struct {
			JobPostings []struct {
				Title        string `json:"title"`
				Location     string `json:"locationsText"`
				ExternalPath string `json:"externalPath"`
			} `json:"jobPostings"`
		}

		if err := json.NewDecoder(resp.Body).Decode(&result); err != nil {
			continue
		}

		for _, jp := range result.JobPostings {
			jobs = append(jobs, Job{
				Title:      Clean(jp.Title),
				Company:    t.company,
				Location:   jp.Location,
				Salary:     "Not disclosed",
				Experience: "Fresher/Associate",
				Source:     "Workday (" + t.company + ")",
				Link:       "https://" + t.tenant + ".wd3.myworkdayjobs.com" + jp.ExternalPath,
				Domain:     "Tech/Enterprise",
			})
		}
	}

	return jobs, nil
}

// --- PUNE COMPANIES ---
type puneCompany struct {
	Name     string
	URL      string
	TitleTag string
}

var puneCompanies = []puneCompany{
	{"Persistent Systems", "https://www.persistent.com/careers/current-openings/", "h2"},
	{"KPIT Technologies", "https://careers.kpit.com/jobs", ".job-title"},
	{"Zensar Technologies", "https://www.zensar.com/careers", "h3"},
	{"Bajaj Finserv", "https://www.bajajfinserv.in/careers", "h3"},
	{"Cummins India", "https://www.cummins.com/careers", "h2"},
}

func ScrapePuneCompanies(keyword, _ string) ([]Job, error) {
	var jobs []Job
	keyLower := strings.ToLower(keyword)

	for _, co := range puneCompanies {
		html, err := FetchPage(co.URL)
		if err != nil {
			continue
		}

		sections := strings.Split(html, "<li")
		for _, section := range sections {
			text := StripTags(section)
			if len(text) < 10 || len(text) > 500 {
				continue
			}

			textLower := strings.ToLower(text)
			words := strings.Fields(keyLower)
			match := false
			for _, w := range words {
				if len(w) > 2 && strings.Contains(textLower, w) {
					match = true
					break
				}
			}
			if !match {
				continue
			}

			link := co.URL
			if l := ExtractBetween(section, `href="`, `"`); l != "" {
				if !strings.HasPrefix(l, "http") {
					parts := strings.SplitN(co.URL, "/", 4)
					if len(parts) >= 3 {
						link = parts[0] + "//" + parts[2] + l
					}
				} else {
					link = l
				}
			}

			title := Clean(text)
			if len(title) > 80 {
				title = title[:80] + "..."
			}

			jobs = append(jobs, Job{
				Title:      title,
				Company:    co.Name,
				Location:   "Pune",
				Salary:     "Not disclosed",
				Experience: "Fresher",
				Source:     "Company Career Page",
				Link:       link,
				Domain:     "Tech",
			})

			if len(jobs) >= 3 {
				break
			}
		}
	}

	return jobs, nil
}

// --- ARBEITNOW ---
func ScrapeArbeitnow(keyword, location string) ([]Job, error) {
	var jobs []Job
	url := "https://www.arbeitnow.com/api/job-board-api"
	html, err := FetchPage(url)
	if err != nil {
		return jobs, err
	}

	var data struct {
		Data []struct {
			Title       string `json:"title"`
			CompanyName string `json:"company_name"`
			URL         string `json:"url"`
			Location    string `json:"location"`
			Remote      bool   `json:"remote"`
		} `json:"data"`
	}
	if err := json.Unmarshal([]byte(html), &data); err != nil {
		return jobs, err
	}

	keyLower := strings.ToLower(keyword)
	for _, item := range data.Data {
		if !strings.Contains(strings.ToLower(item.Title), keyLower) && keyLower != "" {
			continue
		}

		loc := item.Location
		if item.Remote {
			loc = "Remote"
		}

		jobs = append(jobs, Job{
			Title:      Clean(item.Title),
			Company:    item.CompanyName,
			Location:   loc,
			Salary:     "Not disclosed",
			Experience: "Various",
			Source:     "Arbeitnow",
			Link:       item.URL,
			Domain:     "Tech",
		})
	}
	return jobs, nil
}

// --- JOBICY ---
func ScrapeJobicy(keyword, _ string) ([]Job, error) {
	var jobs []Job
	url := "https://jobicy.com/api/v2/remote-jobs?industry=engineering"
	html, err := FetchPage(url)
	if err != nil {
		return jobs, err
	}

	var data struct {
		Jobs []struct {
			JobTitle    string `json:"jobTitle"`
			CompanyName string `json:"companyName"`
			URL         string `json:"url"`
			JobGeo      string `json:"jobGeo"`
			JobLevel    string `json:"jobLevel"`
		} `json:"jobs"`
	}
	if err := json.Unmarshal([]byte(html), &data); err != nil {
		return jobs, err
	}

	keyLower := strings.ToLower(keyword)
	for _, item := range data.Jobs {
		if !strings.Contains(strings.ToLower(item.JobTitle), keyLower) && keyLower != "" {
			continue
		}

		jobs = append(jobs, Job{
			Title:      Clean(item.JobTitle),
			Company:    item.CompanyName,
			Location:   item.JobGeo,
			Salary:     "Not disclosed",
			Experience: item.JobLevel,
			Source:     "Jobicy",
			Link:       item.URL,
			Domain:     "Tech",
		})
	}
	return jobs, nil
}
