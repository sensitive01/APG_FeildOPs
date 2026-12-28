-- Fallback RPC for creating Cluster Heads and Field Agents (SAU) when the
-- create-field-agent Edge Function is unavailable on self-hosted instances.
-- Mirrors supabase/functions/create-field-agent/index.ts.

CREATE OR REPLACE FUNCTION public.admin_create_user(
    p_full_name TEXT,
    p_email TEXT,
    p_password TEXT,
    p_phone TEXT DEFAULT '',
    p_username TEXT DEFAULT '',
    p_cluster_id UUID DEFAULT NULL,
    p_role TEXT DEFAULT 'FIELD_AGENT'
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, extensions
AS $$
DECLARE
    v_role TEXT;
    v_email TEXT;
    v_full_name TEXT;
    v_username TEXT;
    v_first_name TEXT;
    v_base TEXT;
    v_prefix TEXT;
    v_candidate TEXT;
    v_suffix INT := 2;
    v_user_id UUID;
BEGIN
    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'Forbidden: only ADMIN can create users'
            USING ERRCODE = '42501';
    END IF;

    v_full_name := btrim(COALESCE(p_full_name, ''));
    v_email := lower(btrim(COALESCE(p_email, '')));

    IF v_full_name = '' OR v_email = '' OR COALESCE(p_password, '') = '' THEN
        RAISE EXCEPTION 'fullName, email, and password are required';
    END IF;

    IF length(p_password) < 6 THEN
        RAISE EXCEPTION 'Password must be at least 6 characters';
    END IF;

    v_role := CASE
        WHEN upper(btrim(COALESCE(p_role, ''))) = 'CLUSTER_HEAD' THEN 'CLUSTER_HEAD'
        ELSE 'FIELD_AGENT'
    END;

    IF EXISTS (SELECT 1 FROM auth.users WHERE lower(email) = v_email) THEN
        RAISE EXCEPTION 'A user with this email already exists.';
    END IF;

    IF btrim(COALESCE(p_username, '')) <> '' THEN
        v_username := btrim(p_username);
        IF EXISTS (SELECT 1 FROM public.user_profiles WHERE lower(username) = lower(v_username)) THEN
            RAISE EXCEPTION 'Username "%" is already taken. Please choose another username.', v_username;
        END IF;
    ELSE
        v_prefix := CASE WHEN v_role = 'CLUSTER_HEAD' THEN 'ch' ELSE 'fa' END;
        v_first_name := split_part(v_full_name, ' ', 1);
        v_base := regexp_replace(lower(v_first_name), '[^a-z0-9]', '', 'g');
        IF v_base = '' THEN
            v_base := regexp_replace(lower(split_part(v_email, '@', 1)), '[^a-z0-9]', '', 'g');
        END IF;
        v_candidate := v_prefix || '.' || v_base;
        WHILE EXISTS (SELECT 1 FROM public.user_profiles WHERE lower(username) = lower(v_candidate)) LOOP
            v_candidate := v_prefix || '.' || v_base || v_suffix::TEXT;
            v_suffix := v_suffix + 1;
        END LOOP;
        v_username := v_candidate;
    END IF;

    v_user_id := gen_random_uuid();

    INSERT INTO auth.users (
        id,
        instance_id,
        aud,
        role,
        email,
        encrypted_password,
        email_confirmed_at,
        created_at,
        updated_at,
        raw_user_meta_data,
        raw_app_meta_data,
        is_sso_user,
        is_anonymous
    ) VALUES (
        v_user_id,
        '00000000-0000-0000-0000-000000000000',
        'authenticated',
        'authenticated',
        v_email,
        crypt(p_password, gen_salt('bf', 10)),
        now(),
        now(),
        now(),
        jsonb_build_object(
            'username', v_username,
            'full_name', v_full_name,
            'role', v_role,
            'must_change_password', true
        ),
        jsonb_build_object('provider', 'email', 'providers', ARRAY['email']::TEXT[]),
        false,
        false
    );

    IF btrim(COALESCE(p_phone, '')) <> '' THEN
        UPDATE public.user_profiles
        SET phone = btrim(p_phone)
        WHERE id = v_user_id;
    END IF;

    IF p_cluster_id IS NOT NULL THEN
        IF v_role = 'CLUSTER_HEAD' THEN
            INSERT INTO public.cluster_heads (cluster_id, user_id, is_active)
            VALUES (p_cluster_id, v_user_id, true);
        ELSE
            INSERT INTO public.field_agent_cluster_assignments (agent_id, cluster_id, is_active)
            VALUES (v_user_id, p_cluster_id, true);
        END IF;
    END IF;

    RETURN v_user_id;
END;
$$;

REVOKE ALL ON FUNCTION public.admin_create_user(TEXT, TEXT, TEXT, TEXT, TEXT, UUID, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_create_user(TEXT, TEXT, TEXT, TEXT, TEXT, UUID, TEXT) TO authenticated;
NOTIFY pgrst, 'reload schema';
