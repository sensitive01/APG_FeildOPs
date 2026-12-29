-- Allow Cluster Heads to assign/reassign households and villages within their own cluster

-- 1. household_agent_assignments: INSERT & UPDATE for CLUSTER_HEAD
DROP POLICY IF EXISTS "haa_insert_cluster_head" ON public.household_agent_assignments;
CREATE POLICY "haa_insert_cluster_head"
ON public.household_agent_assignments FOR INSERT TO authenticated
WITH CHECK (
    public.is_cluster_head()
    AND (
        EXISTS (
            SELECT 1 FROM public.households h
            WHERE h.id = household_id
              AND h.cluster_id = public.get_my_cluster_id()
        )
        OR public.is_household_in_my_cluster(household_id)
    )
);

DROP POLICY IF EXISTS "haa_update_cluster_head" ON public.household_agent_assignments;
CREATE POLICY "haa_update_cluster_head"
ON public.household_agent_assignments FOR UPDATE TO authenticated
USING (
    public.is_cluster_head()
    AND (
        EXISTS (
            SELECT 1 FROM public.households h
            WHERE h.id = household_id
              AND h.cluster_id = public.get_my_cluster_id()
        )
        OR EXISTS (
            SELECT 1 FROM public.field_agent_cluster_assignments faca
            WHERE faca.agent_id = household_agent_assignments.agent_id
              AND faca.cluster_id = public.get_my_cluster_id()
              AND faca.is_active = true
        )
    )
)
WITH CHECK (
    public.is_cluster_head()
    AND (
        EXISTS (
            SELECT 1 FROM public.households h
            WHERE h.id = household_id
              AND h.cluster_id = public.get_my_cluster_id()
        )
        OR EXISTS (
            SELECT 1 FROM public.field_agent_cluster_assignments faca
            WHERE faca.agent_id = household_agent_assignments.agent_id
              AND faca.cluster_id = public.get_my_cluster_id()
              AND faca.is_active = true
        )
    )
);

-- 2. households: UPDATE for CLUSTER_HEAD (for assigned_agent_id updates)
DROP POLICY IF EXISTS "hh_update_cluster_head" ON public.households;
CREATE POLICY "hh_update_cluster_head"
ON public.households FOR UPDATE TO authenticated
USING (
    public.is_cluster_head()
    AND (
        cluster_id = public.get_my_cluster_id()
        OR public.is_household_in_my_cluster(id)
    )
)
WITH CHECK (
    public.is_cluster_head()
    AND (
        cluster_id = public.get_my_cluster_id()
        OR public.is_household_in_my_cluster(id)
    )
);

-- 3. field_agent_cluster_assignments: INSERT & UPDATE for CLUSTER_HEAD
DROP POLICY IF EXISTS "faca_insert_cluster_head" ON public.field_agent_cluster_assignments;
CREATE POLICY "faca_insert_cluster_head"
ON public.field_agent_cluster_assignments FOR INSERT TO authenticated
WITH CHECK (
    public.is_cluster_head()
    AND cluster_id = public.get_my_cluster_id()
);

DROP POLICY IF EXISTS "faca_update_cluster_head" ON public.field_agent_cluster_assignments;
CREATE POLICY "faca_update_cluster_head"
ON public.field_agent_cluster_assignments FOR UPDATE TO authenticated
USING (
    public.is_cluster_head()
    AND cluster_id = public.get_my_cluster_id()
)
WITH CHECK (
    public.is_cluster_head()
    AND cluster_id = public.get_my_cluster_id()
);
