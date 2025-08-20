-- RLS and policies for AI News Hub

-- Enable RLS on core tables
ALTER TABLE IF EXISTS public.articles ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.user_interactions ENABLE ROW LEVEL SECURITY;

-- Read-only access to approved articles for anonymous users
DROP POLICY IF EXISTS "articles_select_approved_for_anon" ON public.articles;
CREATE POLICY "articles_select_approved_for_anon"
ON public.articles
FOR SELECT
USING (status = 'approved');

-- Anonymous insert-only access for user_interactions (no select/update/delete)
DROP POLICY IF EXISTS "user_interactions_insert_anon" ON public.user_interactions;
CREATE POLICY "user_interactions_insert_anon"
ON public.user_interactions
FOR INSERT
WITH CHECK (true);

-- Note:
-- The view public.published_articles will rely on the underlying table policy
-- to ensure only approved rows are visible. No separate RLS for the view needed.



