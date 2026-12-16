-- Allow Cluster Heads to view all households in their cluster (including newly created unassigned households)
-- and update is_answered on household_questions belonging to their cluster.

DROP POLICY IF EXISTS hh_select_cluster_head ON public.households;
CREATE POLICY hh_select_cluster_head ON public.households
  FOR SELECT USING (
    public.current_user_role() = 'CLUSTER_HEAD'
    AND (
      cluster_id = public.get_my_cluster_id()
      OR public.is_household_in_my_cluster(id)
    )
  );

DROP POLICY IF EXISTS hq_update_ch ON public.household_questions;
CREATE POLICY hq_update_ch ON public.household_questions
  FOR UPDATE USING (
    public.current_user_role() = 'CLUSTER_HEAD'
    AND (
      public.is_household_in_my_cluster(household_id)
      OR EXISTS (
        SELECT 1 FROM public.households h
        WHERE h.id = household_id AND h.cluster_id = public.get_my_cluster_id()
      )
    )
  )
  WITH CHECK (
    public.current_user_role() = 'CLUSTER_HEAD'
    AND (
      public.is_household_in_my_cluster(household_id)
      OR EXISTS (
        SELECT 1 FROM public.households h
        WHERE h.id = household_id AND h.cluster_id = public.get_my_cluster_id()
      )
    )
  );
