# AI News Hub - Project Context for Qwen Code

This document provides essential context for Qwen Code to understand and assist with the `ai_news_hub` project.

## Project Overview

AI News Hub is a full-stack web application designed to aggregate, process, and display AI-related news. The core architecture leverages `n8n` workflows for backend automation (data fetching, AI processing) and a React frontend for user interaction, with Supabase (PostgreSQL) serving as the central database.

- **Frontend:** React (Vite), TypeScript, Supabase JS client.
- **Backend:** n8n workflows (automated data fetching, AI processing, data management).
- **Database:** Supabase (PostgreSQL) with Row Level Security (RLS) policies.
- **Primary Goal:** Create a clean, functional news feed similar to Techmeme, displaying AI news articles processed by automated workflows.

## Key Directories and Files

- **`/frontend`**: Contains the React application.
  - `package.json`: Defines dependencies (`@supabase/supabase-js`, `react`, `vite`) and scripts (`dev`, `build`, `lint`).
  - `src/App.tsx`: Main application component, fetching and displaying articles from the `published_articles` view, handling real-time updates, and recording user interactions.
  - `src/lib/supabaseClient.ts`: Initializes the Supabase client using environment variables.
  - `src/App.css`: Styles the application with a focus on a functional, non-modern aesthetic.
- **`/database`**: Contains SQL files defining the database schema and security policies.
  - `schema.sql`: Defines tables (`articles`, `system_statistics`, `news_sources`, etc.), views (`published_articles`, `trending_articles`), indexes, triggers, and initial data. Includes AI-specific fields like `ai_summary`, `sentiment`, `topics`, `quality_score`.
  - `rls_policies.sql`: Configures Row Level Security, allowing anonymous users to read approved articles and insert user interactions.
- **`/docs`**: Contains project documentation.
  - `overview.md`: Describes the overall system architecture, n8n workflow design (news fetching, AI processing, personalization), and frontend display logic.
- **`/implementation-plan.mdc`**: Tracks the project's implementation progress, showing completed steps (directory setup, frontend scaffolding) and pending tasks (n8n workflow integration, Supabase RLS/schema import).

## Development Workflow

1.  **Frontend Development**: Work within the `/frontend` directory. Use `npm run dev` to start the development server.
2.  **Backend Logic (n8n)**: Design and manage workflows in the n8n interface. Workflows are responsible for fetching news, using AI APIs for processing, and writing data to the Supabase database.
3.  **Database Management**: Define and modify the schema in `/database/schema.sql`. Security policies are in `/database/rls_policies.sql`. These need to be executed in the Supabase SQL editor.
4.  **Environment Variables**: The frontend uses a `.env` file (example in `.env.example`) to store Supabase connection details (`VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`).

## Building and Running

- **Frontend:**
  - Install dependencies: `cd frontend && npm install`
  - Development server: `npm run dev`
  - Production build: `npm run build`
  - Linting: `npm run lint`

## Key Technical Points

- **Data Flow:** n8n workflows -> Supabase DB -> React Frontend (reads `published_articles` view).
- **Real-time Updates:** The frontend subscribes to new articles in Supabase and updates the list dynamically.
- **User Interaction Tracking:** Basic click/view tracking is implemented via the `user_interactions` table.
- **Content Filtering:** The frontend filters articles by a minimum quality score and allows text search. The backend RLS ensures only `approved` articles are readable by the public.