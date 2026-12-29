-- Admin-only RPC to permanently delete a cluster cleanly,
-- unlinking restricted assignment FKs while preserving households, surveys, and user accounts.

CREATE OR REPLACE FUNCTION public.admin_delete_cluster(p_cluster_id UUID)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'Only administrators can delete clusters.'
            USING ERRCODE = '42501';
    END IF;

    IF p_cluster_id IS NULL THEN
        RAISE EXCEPTION 'Cluster ID is required.';
    END IF;

    -- Unlink households and bulletins from this cluster
    UPDATE public.households
    SET cluster_id = NULL
    WHERE cluster_id = p_cluster_id;

    UPDATE public.bulletins
    SET target_cluster_id = NULL
    WHERE target_cluster_id = p_cluster_id;

    -- Remove restricted FK assignment rows (without deleting user accounts)
    DELETE FROM public.cluster_heads
    WHERE cluster_id = p_cluster_id;

    DELETE FROM public.field_agent_cluster_assignments
    WHERE cluster_id = p_cluster_id;

    -- Delete cluster
    DELETE FROM public.clusters
    WHERE id = p_cluster_id;
END;
$$;

REVOKE ALL ON FUNCTION public.admin_delete_cluster(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_cluster(UUID) TO authenticated;
