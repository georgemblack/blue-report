import { bindings, defineConfig } from "cf/config";

// The Bluesky feed generator at feedgen.theblue.report. It reads the latest
// top-links.json from the site's R2 bucket.
export default defineConfig({
	worker: {
		name: "blue-report-feedgen",
		compatibilityDate: "2025-04-11",
		entrypoint: "src/index.js",
		workersDev: false,
		previewUrls: false,
		observability: {
			enabled: true,
		},
		domains: ["feedgen.theblue.report"],
		env: {
			BLUE_REPORT: bindings.r2({
				name: "blue-report",
			}),
		},
	},
});
