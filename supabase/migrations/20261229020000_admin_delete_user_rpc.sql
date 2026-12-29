-- Admin-only RPC to permanently delete a user (e.g. Field Agent) cleanly,
-- clearing restricted assignment FKs while preserving historical surveys.

CREATE OR REPLACE FUNCTION public.admin_delete_user(p_user_id UUID)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
BEGIN
    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'Only administrators can delete users.'
            USING ERRCODE = '42501';
    END IF;

    IF p_user_id IS NULL THEN
        RAISE EXCEPTION 'User ID is required.';
    END IF;

    IF p_user_id = auth.uid() THEN
        RAISE EXCEPTION 'You cannot delete your own account.';
    END IF;

    -- Unassign households currently linked to this agent
    UPDATE public.households
    SET assigned_agent_id = NULL
    WHERE assigned_agent_id = p_user_id;

    -- Remove restricted FK assignment rows
    DELETE FROM public.household_agent_assignments
    WHERE agent_id = p_user_id;

    DELETE FROM public.field_agent_cluster_assignments
    WHERE agent_id = p_user_id;

    DELETE FROM public.cluster_heads
    WHERE user_id = p_user_id;

    -- Delete profile and auth account (surveys.agent_id becomes NULL via ON DELETE SET NULL)
    DELETE FROM public.user_profiles
    WHERE id = p_user_id;

    DELETE FROM auth.users
    WHERE id = p_user_id;
END;
$$;

REVOKE ALL ON FUNCTION public.admin_delete_user(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_user(UUID) TO authenticated;
