-- Migration: Longitudinal Survey Rounds (Baseline, Mid-term, End-line)
-- Adds non-destructive survey_round and parent_survey_id columns to public.surveys.

ALTER TABLE public.surveys
  ADD COLUMN IF NOT EXISTS survey_round TEXT NOT NULL DEFAULT 'baseline';

ALTER TABLE public.surveys
  ADD COLUMN IF NOT EXISTS parent_survey_id UUID NULL REFERENCES public.surveys(id) ON DELETE SET NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'surveys_survey_round_check'
  ) THEN
    ALTER TABLE public.surveys
      ADD CONSTRAINT surveys_survey_round_check
      CHECK (survey_round IN ('baseline', 'mid_term', 'end_line'));
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_surveys_household_round
  ON public.surveys (household_id, survey_round, created_at DESC);
