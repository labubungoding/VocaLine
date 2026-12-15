# VocaLine

VocaLine provides patient tablets and a nurse station dashboard. Patients can call a nurse using an on-screen button or speak to the tablet. Nurses view and handle alarms in the dashboard. Administrators manage wards, rooms, beds, tablets, staff, and schedules.

The application consists of a browser frontend, a Node.js and TypeScript backend, a Python speech and language service, and PostgreSQL. VocaLine is a support tool and does not replace clinical assessment or hospital emergency procedures.

## Security and privacy

Do not commit `.env` files, credentials, private keys, production data, or patient information. The tracked `.env.example` files contain configuration placeholders only. Patient details have been redacted from the nurse dashboard, patient conversation, reminder, session-end, and tablet deactivation mockups. Review all sample data before using this project with real patient information.

The project has no license for its original code or design assets. Public visibility does not grant permission to reuse them. Third-party model notices are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Confirm that you have permission to publish and use all contributed code, designs, and data before deployment.

For security reports, use GitHub's private vulnerability reporting for this repository if it is enabled. Do not post credentials, patient information, or exploitable details in a public issue.

## Collaborators

| Name | Role | Contribution |
| --- | --- | --- |
| **ALKHALIFI ZIKRI HADY** | Project Manager & QA Tester | Project coordination, end-to-end integration checks, clinical emergency scenario verification, and security/privacy review. |
| **DZHILLAN DZHALILA** | Frontend Developer | Patient tablet experience, Vine avatar, nurse station, ward map, and real-time alarm interface. |
| **RENDI WAHYUDI** | Machine Learning Engineer | Intent and emotion models, speech processing, voice configuration, and safety rules for generated responses. |
| **KHAIRUNNISA MUHARDI** | UI/UX Designer | Interface and design system for patient tablets and staff workstations, including age-adapted patient experiences. |
| **AKHTAR FADHILAH** | Backend Developer | Node.js and TypeScript backend, real-time events, PostgreSQL schema, authentication, and email delivery. |

## Features

- Patient tablet registration, pairing, activation, voice interaction, reminders, and emergency alarms.
- Teen, adult, and older-adult personas, voice activity detection, wake-word mode, and interruption while Vine is speaking.
- Nurse dashboard with a ward map, alarm queue and handling, schedules, and live updates.
- Admin pages for wards, rooms, beds, tablets, nurses, settings, and alarm statistics.
- Staff sessions, invitation and recovery links, role checks, and ward access restrictions.
- Speech and text processing through the ML service. Application alarm levels are red, orange, and green. Test alarms have a separate status.
- Optional connection to a hospital system through the configured adapter.

## Services

| Service | Location | Purpose |
| --- | --- | --- |
| Web | `frontend/` | Browser app built with Vite and served by Caddy |
| Backend | `backend/` | API, PostgreSQL access, authentication, alarms, and server-sent events |
| ML | `ml/` | FastAPI service for speech, intent, conversation, and reminders |
| Database | PostgreSQL | Application data and schema migrations |

The tablet sends requests to the backend. The backend calls the ML service using `ML_API_KEY`; this key is never sent to the browser. The ML streaming conversation endpoint is `/converse-stream`. The backend tablet endpoint is `/api/tablet/utterance`.

## Run with Docker Compose

Requirements: Docker Engine and Docker Compose.

1. Copy `.env.example` to `.env`.
2. Set `POSTGRES_PASSWORD`, `APP_URL`, and `ML_API_KEY`. Set an STT or LLM provider key if the selected provider requires one.
3. For a local run without Cloudflare Tunnel, remove or clear `COMPOSE_PROFILES=tunnel`. To use the tunnel, keep the profile and set `TUNNEL_TOKEN`.
4. Start the services:

   ```sh
   docker compose up -d --build
   ```

By default, the web service is available at `http://localhost:8088`. Main pages are `/tablet`, `/nurse`, `/nurse/schedule`, and `/admin`. Database migrations run when the backend starts.

Useful commands:

```sh
docker compose ps
docker compose logs -f backend ml web
```

## Development

Frontend commands, from the `frontend/` directory:

```sh
npm ci
npm run dev
npm run build
```

The backend requires Node.js 22.6 or newer. Available scripts are `start`, `migrate`, and `typecheck`, listed in `backend/package.json`.

The ML service and its configuration are in `ml/`. API schemas and integration guides are in `ml/docs/`. Runtime settings are in `.env.example` and `ml/config/`.

For ML development, install the full dependency set from the `ml/` directory with `pip install -r requirements.txt`. This file includes runtime dependencies and training/evaluation tools.

## API routes

The browser-facing API is served under `/api`. Main routes include:

- `POST /api/auth/login` and `POST /api/auth/logout`
- `POST /api/tablet/register`, `GET /api/tablet/state`, and `POST /api/tablet/utterance`
- `POST /api/tablet/alarms` for tablet alarms
- `GET /api/events` for authenticated server-sent events
- Nurse routes under `/api/nurse/`
- Admin routes under `/api/admin/`

The ML service has a separate API. Its streaming conversation route is `POST /converse-stream`; request and event formats are described in [ml/docs/integrasi.md](ml/docs/integrasi.md) and `ml/src/api/schemas.py`. The ML endpoint `GET /pengaturan-suara` is available to registered tablets through `/api/tablet/voice-settings`.

## Repository layout

```text
backend/       API, database migrations, email, and application services
frontend/      Tablet, nurse, and admin pages
ml/            Speech and language service, models, configuration, and documentation
cloudflared/   Cloudflare Tunnel configuration example
docker-compose.yml
.env.example
```
