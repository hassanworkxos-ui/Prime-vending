# Prime Vending — Website Guide

Clean, zero-build **HTML5 + CSS3 + ES6+ JavaScript** English website with an integrated CMS/CRM Admin Panel (`#admin`).

## Quick Start (Local Server)
Run the included PowerShell server from this folder:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "serve.ps1" -Port 8080
```
Then open:
- **Website:** `http://localhost:8080/`
- **Admin Panel:** `http://localhost:8080/#admin` (or click the account icon in the header)

## Folder Layout
```text
prime-vending/
├── index.html             # Main semantic HTML page + SEO meta tags
├── css/
│   ├── styles.css         # Public site design system (Light/Dark + animations)
│   └── admin.css          # Admin panel styles (lazy-loaded only on #admin)
├── js/
│   ├── i18n-core.js       # English website copy dictionary
│   ├── core.js            # Data store (localStorage), salted SHA-256 auth, URL/image sanitizers
│   ├── app.js             # Public UI rendering, forms, booking slots, scroll & parallax effects
│   └── admin.js           # CMS/CRM dashboard (lazy-loaded only on #admin)
├── assets/
│   ├── hero-logo.svg      # Main hero brushed-gold & charcoal PV monogram
│   └── favicon.svg        # Browser tab icon
├── sitemap.xml            # Search engine sitemap
├── robots.txt             # Search crawler instructions
├── manifest.webmanifest   # Web app manifest
└── serve.ps1              # Zero-dependency local HTTP server
```

## How to Customize Common Things
- **Change the main logo picture:** Replace `assets/hero-logo.svg` (or upload a `.jpg`/`.png`/`.webp` inside **Admin → Website Studio → Logo & Images**).
- **Change phone, email, WhatsApp, or social links:** Open **Admin → SEO & Settings → Business & Social** (or edit `biz` inside `js/core.js`).
- **Change colors, fonts, or animations:** Open **Admin → Website Studio** or **Admin → Animation Studio**.
- **Edit website text:** Edit `js/i18n-core.js` (or override Hero/FAQs directly in **Admin**).
- **First-time Admin login:** Visit `#admin` and create your username + 10+ character password (no hardcoded passwords are stored in code).

## Deployment
Upload the entire folder as-is to **Netlify**, **Vercel**, **Cloudflare Pages**, or **GitHub Pages** — no build step required.
> **Security note:** The built-in admin panel stores data locally in the browser (`localStorage`). For multi-user production hosting, connect it to a server-side backend over HTTPS.
