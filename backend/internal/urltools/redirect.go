package urltools

import (
	"fmt"
	"net/http"
	"net/url"
	"slices"
	"strings"
	"time"
)

var redirectStatusCodes = []int{http.StatusMovedPermanently, http.StatusFound, http.StatusSeeOther, http.StatusTemporaryRedirect, http.StatusPermanentRedirect}

// Sites where a redirect should not be followed.
// i.e. Links to standard nature.com articles redirect to a redirect service, which then redirect back to the article. This is stupid.
var noRedirectHosts = []string{"www.nature.com", "link.springer.com", "www.azcentral.com"}

// Some sites (like Wikipedia) block Go's default user agent, so we name
// ourselves instead. Pretending to be a browser doesn't help: blocking sites
// block it too, and some shorteners (like forms.gle) then answer with a page
// instead of a redirect.
const userAgent = "Mozilla/5.0 (compatible; BlueReport/1.0; +https://theblue.report)"

var redirectClient = &http.Client{
	CheckRedirect: func(req *http.Request, via []*http.Request) error {
		return http.ErrUseLastResponse
	},
	Timeout: 5 * time.Second,
}

// FindRedirect attempts to find the destination URL from a given source URL. If no redirect is found, an empty string is returned.
// Up to two redirects are followed. (Anything more than that is likely a scummy link.)
func FindRedirect(input string) string {
	if parsed, err := url.Parse(input); err == nil && slices.Contains(noRedirectHosts, parsed.Hostname()) {
		return ""
	}

	// Check for a first redirect. If the site doesn't answer, it could be
	// blocking us, so assume no redirect.
	first := nextLocation(input)
	if first == "" || untrusted(input, first) {
		return ""
	}

	// Check for a second redirect. If there isn't a good one, the first is
	// where the link ends.
	second := nextLocation(first)
	if second == "" || untrusted(input, second) {
		return first
	}
	return second
}

// nextLocation requests a URL and returns where it redirects to, or "" if
// it doesn't redirect or the request fails.
func nextLocation(input string) string {
	req, err := http.NewRequest(http.MethodGet, input, nil)
	if err != nil {
		return ""
	}
	req.Header.Set("User-Agent", userAgent)
	resp, err := redirectClient.Do(req)
	if err != nil {
		return ""
	}
	resp.Body.Close()
	location := resp.Header.Get("Location")
	if !slices.Contains(redirectStatusCodes, resp.StatusCode) || location == "" {
		return ""
	}
	return resolveLocation(input, location)
}

// Given a URL, and the 'Location' header of its redirect, return the final destination URL. Examples:
//   - Absolute URIs: 'https://theblue.report', 'https://theblue.report/something' -> 'https://theblue.report/something'
//   - Absolute Path: 'https://theblue.report', '/something' -> 'https://theblue.report/something'
//   - Relative Path: 'https://theblue.report/something', 'else' -> 'https://theblue.report/something/else'
func resolveLocation(originalURL, location string) string {
	orig, err := url.Parse(originalURL)
	if err != nil {
		return originalURL
	}
	loc, err := url.Parse(location)
	if err != nil {
		return originalURL
	}

	if loc.IsAbs() {
		return loc.String()
	}

	// If the location is prefixed with a '/', it is an absolute path
	if strings.HasPrefix(location, "/") {
		orig.Path = location
		return orig.String()
	}

	// Otherwise, assume this is a relative path. Yikes!
	if strings.HasSuffix(originalURL, "/") {
		return fmt.Sprintf("%s%s", originalURL, location)
	}
	return fmt.Sprintf("%s/%s", originalURL, location)
}

// Path segments of pages a site sends visitors it won't serve (a login
// wall, a cookie consent page, a bot check), rather than a real new home
// for the link. For example, Instagram sends us to /accounts/login/.
var wallSegments = []string{
	"login", "signin", "sign-in", "sign_in", "auth", "authorize", "sso",
	"consent", "captcha", "challenge", "checkpoint", "verify",
}

// Sites that only exist for sign-in or consent pages.
var wallHosts = []string{"accounts.google.com", "consent.google.com", "consent.youtube.com", "guce.yahoo.com"}

// untrusted reports whether a redirect from source to destination should be
// ignored: it lands on a honeypot service (like TollBit), a login, consent
// or bot-check page, or the front page of the same site when the link was
// to a specific page (usually a deleted article or a blocked request).
func untrusted(source, destination string) bool {
	dest, err := url.Parse(destination)
	if err != nil {
		return true
	}
	host := dest.Hostname()
	if strings.HasPrefix(host, "tollbit.") || slices.Contains(wallHosts, host) {
		return true
	}
	for segment := range strings.SplitSeq(strings.ToLower(dest.Path), "/") {
		if slices.Contains(wallSegments, segment) {
			return true
		}
	}
	src, err := url.Parse(source)
	if err != nil {
		return false
	}
	return frontPage(dest) && !frontPage(src) && site(dest) == site(src)
}

func frontPage(u *url.URL) bool {
	return u.Path == "" || u.Path == "/"
}

// site is a URL's host without "www.", so example.com and www.example.com
// count as the same site.
func site(u *url.URL) string {
	return strings.TrimPrefix(u.Hostname(), "www.")
}
