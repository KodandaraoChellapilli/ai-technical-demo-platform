# Convenience targets for the AI-Powered Technical Demo Automation Platform.
# Status: PLANNED. Targets that depend on backend/frontend code (not yet implemented)
# are stubbed with an explanatory message rather than silently failing or faking success.

.PHONY: infra-up infra-down backend-dev frontend-dev test help

help:
	@echo "infra-up      Start Postgres/Redis/object-storage via Docker Compose"
	@echo "infra-down    Stop local infrastructure"
	@echo "backend-dev   Run FastAPI dev server (requires Phase 1 backend skeleton)"
	@echo "frontend-dev  Run Next.js dev server (requires Phase 1 frontend skeleton)"
	@echo "test          Run backend + frontend test suites (requires implemented code)"

infra-up:
	docker-compose up -d postgres redis object-storage

infra-down:
	docker-compose down

backend-dev:
	@test -f backend/app/main.py && (cd backend && uvicorn app.main:app --reload) || \
		echo "backend/app/main.py does not exist yet — see planning/FEATURE_TICKETS.md TICKET-0101"

frontend-dev:
	@test -f frontend/package.json && (cd frontend && npm run dev) || \
		echo "frontend/package.json does not exist yet — see planning/FEATURE_TICKETS.md TICKET-0102"

test:
	@test -f backend/pyproject.toml && (cd backend && pytest) || echo "No backend tests yet."
	@test -f frontend/package.json && (cd frontend && npm test) || echo "No frontend tests yet."
