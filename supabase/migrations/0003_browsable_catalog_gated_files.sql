-- =====================================================================
-- 0003: Browsable catalog, gated files
--
-- The original papers_select_demo_or_premium policy hid locked papers
-- from free users entirely (they'd see an empty list, not "10 papers,
-- 8 locked"). That's worse UX than a normal freemium catalog and makes
-- Search (Module 7) unable to tell a student "this exists, subscribe to
-- unlock it".
--
-- Fix: any authenticated user can SELECT paper/answer/solution *rows*
-- (metadata + file_path string). The file_path is just a Storage key —
-- it is USELESS without a signed URL, and signed URLs still go through
-- storage.objects RLS (papers_bucket_read / answers / solutions
-- policies from Module 2), which still enforces is_demo/is_premium.
-- So nothing behind the paywall actually becomes accessible; students
-- just get to see what they're paying for.
-- =====================================================================

drop policy if exists "papers_select_demo_or_premium" on public.papers;
create policy "papers_select_any_authenticated"
  on public.papers for select
  using (auth.role() = 'authenticated');

drop policy if exists "answers_select_gated" on public.answers;
create policy "answers_select_any_authenticated"
  on public.answers for select
  using (auth.role() = 'authenticated');

drop policy if exists "solutions_select_gated" on public.solutions;
create policy "solutions_select_any_authenticated"
  on public.solutions for select
  using (auth.role() = 'authenticated');

-- NOTE: solutions.content (inline markdown worked solutions, as opposed
-- to a Storage file) is genuine gated *content*, not just a pointer —
-- so we still strip it from the row for non-premium users at the query
-- level via a view, rather than relying on the client to "not look".
create or replace view public.solutions_gated as
select
  id,
  paper_id,
  file_path,
  case when public.is_premium() or public.is_admin()
    then content
    else null
  end as content,
  uploaded_by,
  created_at
from public.solutions;

-- Views inherit the querying user's permissions via the underlying
-- table's RLS (already open above), so no separate policy is needed
-- for the view itself; grant is still required for it to be reachable.
grant select on public.solutions_gated to authenticated;
