export const siteConfig = {
  appName: process.env.NEXT_PUBLIC_APP_NAME ?? "eDemand",
  version: process.env.NEXT_PUBLIC_VERSION ?? "",
  environment: process.env.NEXT_PUBLIC_ENVIRONMENT ?? "",
  title: "eDemand - Your On-Demand Service Booking Platform",
  description:
    "eDemand connects you with trusted local service providers for home services, repairs, maintenance, and professional services. Book verified experts, track appointments, and get instant quotes. Your one-stop platform for all service needs.",
  keywords: [
    "on-demand services",
    "home services",
    "service booking app",
    "professional services",
    "local service providers",
    "handyman services",
    "home maintenance",
    "service marketplace",
    "instant booking",
    "expert services",
    "home repair",
    "service professionals",
    "trusted providers",
    "service platform",
    "local experts",
    "service scheduling",
    "verified professionals",
    "service appointments",
    "home improvement services",
    "service booking platform",
  ],
  pwaEnabled: true,
  // Parent guard for server-side data fetching. true = dynamic/VPS deploy,
  // pages fetch server-side for SEO. false = static export/shared hosting,
  // no server exists at request time so pages must fetch client-side only.
  seoEnabled: process.env.NEXT_PUBLIC_SEO !== "false",
  // Absolute site origin (e.g. "https://edemand.example.com") — needed to
  // build absolute canonical/OG/twitter URLs. Empty string degrades to
  // relative URLs (still valid HTML) if the env var isn't set.
  siteUrl: process.env.NEXT_PUBLIC_SITE_URL ?? "",
  // Existing asset (public/icon.png) — used as the OG/twitter image
  // fallback when a page's SEO settings don't specify one.
  defaultOgImage: "/icon.png",
  // GA4 measurement + Microsoft Clarity project id — loaded only after
  // analytics consent is granted (see components/layout/consent-scripts.tsx).
  gaMeasurementId: process.env.NEXT_PUBLIC_GA_MEASUREMENT_ID,
  clarityProjectId: process.env.NEXT_PUBLIC_CLARITY_PROJECT_ID,
  // Google AdSense publisher id (e.g. "ca-pub-1234567890123456"). Loaded
  // unconditionally in pages/_document.tsx — Google's Consent Mode v2 stub
  // (also in _document.tsx) already tells adsbygoogle.js to serve
  // non-personalized ads only until consent is granted, so no separate
  // consent gate is needed here the way GA4/Clarity have one.
  adsenseClientId: process.env.NEXT_PUBLIC_ADSENSE_CLIENT_ID,
  // Purely cosmetic: where a map's pin starts before geolocation resolves
  // or the user searches/drags/picks a spot — never sent to an API, never
  // auto-saved as a real location. Each brand running this app should set
  // these to their own service area instead of inheriting eDemand's.
  defaultMapCenter: {
    lat: Number(process.env.NEXT_PUBLIC_DEFAULT_MAP_LAT) || 23.2419,
    lng: Number(process.env.NEXT_PUBLIC_DEFAULT_MAP_LNG) || 69.6669,
  },
};
