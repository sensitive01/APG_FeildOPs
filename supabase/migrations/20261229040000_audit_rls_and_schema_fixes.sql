-- Full-app audit RLS and schema fixes:
-- 1. Fix Cluster Head policies that referenced non-existent public.current_user_role()
-- 2. Add missing columns & unique constraints for structured survey sync & Admin Survey Details
-- 3. Allow HOUSEHOLD users to read user_profiles for assigned agent / bulletin / question author names

-- 1. Fix Cluster Head RLS (use public.is_cluster_head())
DROP POLICY IF EXISTS hh_select_cluster_head ON public.households;
CREATE POLICY hh_select_cluster_head ON public.households
  FOR SELECT TO authenticated
  USING (
    public.is_cluster_head()
    AND (
      cluster_id = public.get_my_cluster_id()
      OR public.is_household_in_my_cluster(id)
    )
  );

DROP POLICY IF EXISTS hq_update_ch ON public.household_questions;
CREATE POLICY hq_update_ch ON public.household_questions
  FOR UPDATE TO authenticated
  USING (
    public.is_cluster_head()
    AND (
      public.is_household_in_my_cluster(household_id)
      OR EXISTS (
        SELECT 1 FROM public.households h
        WHERE h.id = household_id AND h.cluster_id = public.get_my_cluster_id()
      )
    )
  )
  WITH CHECK (
    public.is_cluster_head()
    AND (
      public.is_household_in_my_cluster(household_id)
      OR EXISTS (
        SELECT 1 FROM public.households h
        WHERE h.id = household_id AND h.cluster_id = public.get_my_cluster_id()
      )
    )
  );

-- 2. Structured survey table columns & conflict targets
ALTER TABLE public.household_assets
  ADD COLUMN IF NOT EXISTS asset_data JSONB;

-- Deduplicate before adding unique constraint on (survey_id, asset_type)
DELETE FROM public.household_assets a
USING public.household_assets b
WHERE a.ctid < b.ctid
  AND a.survey_id IS NOT NULL
  AND a.survey_id = b.survey_id
  AND a.asset_type = b.asset_type;

CREATE UNIQUE INDEX IF NOT EXISTS idx_household_assets_survey_asset_type_unique
  ON public.household_assets (survey_id, asset_type);

ALTER TABLE public.crops
  ADD COLUMN IF NOT EXISTS category TEXT,
  ADD COLUMN IF NOT EXISTS crop_rank INTEGER;

DROP INDEX IF EXISTS idx_crops_survey_category_rank;
CREATE UNIQUE INDEX IF NOT EXISTS idx_crops_survey_category_rank
  ON public.crops (survey_id, category, crop_rank);

ALTER TABLE public.employment_seasonality
  ADD COLUMN IF NOT EXISTS jan_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS feb_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS mar_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS apr_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS may_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS jun_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS jul_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS aug_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS sep_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS oct_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS nov_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS dec_available BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS remarks TEXT;

ALTER TABLE public.livestock
  ADD COLUMN IF NOT EXISTS feed_source TEXT,
  ADD COLUMN IF NOT EXISTS market_value NUMERIC,
  ADD COLUMN IF NOT EXISTS remarks TEXT;

ALTER TABLE public.pests_diseases
  ADD COLUMN IF NOT EXISTS crop_stage TEXT,
  ADD COLUMN IF NOT EXISTS animal_stage TEXT,
  ADD COLUMN IF NOT EXISTS infestation_level TEXT,
  ADD COLUMN IF NOT EXISTS attack_frequency TEXT,
  ADD COLUMN IF NOT EXISTS symptoms TEXT,
  ADD COLUMN IF NOT EXISTS disease_type TEXT;

-- 3. Allow HOUSEHOLD users to read user_profiles for assigned agent, bulletin publishers, and question answerers
DROP POLICY IF EXISTS "up_select_household_related" ON public.user_profiles;
CREATE POLICY "up_select_household_related"
ON public.user_profiles FOR SELECT TO authenticated
USING (
  public.is_household_user()
  AND (
    EXISTS (
      SELECT 1 FROM public.households h
      WHERE h.household_user_id = auth.uid()
        AND h.assigned_agent_id = user_profiles.id
    )
    OR EXISTS (
      SELECT 1 FROM public.bulletins b
      WHERE b.is_active = true
        AND b.published_by = user_profiles.id
    )
    OR EXISTS (
      SELECT 1 FROM public.question_answers qa
      JOIN public.household_questions hq ON hq.id = qa.question_id
      JOIN public.households h ON h.id = hq.household_id
      WHERE h.household_user_id = auth.uid()
        AND qa.answered_by = user_profiles.id
    )
  )
);
