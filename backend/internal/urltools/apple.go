package urltools

import "net/url"

// IsAppleNewsURL reports whether a link is on apple.news. These links
// redirect with JavaScript, so the redirect check can't follow them.
func IsAppleNewsURL(input string) bool {
	parsed, err := url.Parse(input)
	if err != nil {
		return false
	}
	return parsed.Hostname() == "apple.news" || parsed.Hostname() == "www.apple.news"
}
