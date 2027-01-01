# Feature 8: Simple deployment on Render

**Status:** The image is built and tested on a laptop. Not yet deployed. Branch `feat/render-deploy`.
**Files:** `Dockerfile`, `.dockerignore`, `render.yaml`, `backend/app/frontend.py`.

## 1. What it does

One container gives the website and the API at one HTTPS address. Render builds and starts it when you push to `main` and CI is green. The database is on Supabase. The login is Amazon Cognito.

```mermaid
flowchart LR
    G["git push"] --> CI["GitHub CI"] --> R["Render: build and start"]
    B["Browser"] -->|HTTPS| R
    R --> DB[("Supabase")]
    B -->|login| C["Cognito"]
```

(Feature 7, Terraform for AWS, is kept for later in pull request 5.)

## 2. Why this solution

- **Render:** you do the usual deployment steps (settings, secrets, migration, logs, rollback) and do not manage a server. HTTPS and an address are included.
- **One container:** no proxy and no CORS settings, because the website and `/api` have the same address.
- **Supabase free:** a real Postgres at no cost.
- **Cognito:** the code already uses it, and it costs nothing for one user.

Limits of the free plans: Render stops the app after 15 minutes without visitors, and the next visit takes about one minute. Supabase pauses a project after 7 days of low use. Make a backup with `pg_dump` yourself.

## 3. How it works

1. The `Dockerfile` builds the website, installs the Python packages, and puts both in a small image.
2. At start, the container runs `alembic upgrade head`, then the API.
3. The API gives a file from the website folder if it exists. Other paths get `index.html`. A wrong `/api` address gives 404.
4. `/api/health` shows the git commit that runs.

## 4. Deploy it the first time

1. **Supabase:** create a project in **East US (Ohio)**. Use a long password with letters and numbers only.
2. Open **Connect**. Copy the **session pooler** address (port 5432). Change the start to `postgresql+asyncpg://` and add `?ssl=require` at the end.
3. **Cognito** (AWS console, region `us-east-2`): create a user pool. Turn **self sign-up off**. Sign in with email.
4. Create an app client for a single-page app: **no client secret**, authorization code flow, scopes `openid` and `email`.
5. Add a login domain.
6. Set the callback URL to `https://job-tracker.onrender.com/auth/callback` and the sign-out URL to `https://job-tracker.onrender.com`. You correct them in step 9.
7. **Merge** this pull request to `main`.
8. **Render:** sign up with GitHub. Select **New**, then **Blueprint**, then this repository. Type in the values that it asks for:

   | Setting | Value |
   |---|---|
   | `DATABASE_URL` | from step 2 |
   | `OPENROUTER_API_KEY` | a new key with a credit limit |
   | `COGNITO_USER_POOL_ID` and `VITE_COGNITO_USER_POOL_ID` | the user pool id |
   | `COGNITO_APP_CLIENT_ID` and `VITE_COGNITO_APP_CLIENT_ID` | the app client id |
   | `COGNITO_DOMAIN` and `VITE_COGNITO_DOMAIN` | the login domain, without `https://` |

9. Look at the address that Render gave. If it is not `https://job-tracker.onrender.com`, correct the two URLs in Cognito.
10. Read the deploy log. Then open `<address>/api/health`. The status is `ok`.
11. In Cognito, create your user with your email.
12. Open the address and log in.

## 5. Deploy a change

1. Make a branch, change something small, and open a pull request.
2. Merge it when CI is green.
3. Watch the deploy in Render. `/api/health` shows the new commit.

**Roll back:** in Render, open **Events** and select **Rollback** on an earlier deploy. A rollback does not undo a database migration. Render turns automatic deploys off after a rollback, so turn them on again.

**Change a `VITE_` value:** deploy again, because the value is inside the built website.
