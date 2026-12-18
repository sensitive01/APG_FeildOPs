-- ============================================================================
-- Storage RLS Policies for Private Bucket: APG_image_proofs
-- ============================================================================
-- Ensures authenticated users (Field Agents, Cluster Heads, Admins) can
-- upload, view/sign, update, and delete image proofs in APG_image_proofs.
-- ============================================================================

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'APG_image_proofs',
  'APG_image_proofs',
  false,
  10485760,
  ARRAY['image/jpeg', 'image/png', 'image/jpg']
)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "apg_image_proofs_select_authenticated" ON storage.objects;
CREATE POLICY "apg_image_proofs_select_authenticated"
  ON storage.objects
  FOR SELECT
  TO authenticated
  USING (bucket_id = 'APG_image_proofs');

DROP POLICY IF EXISTS "apg_image_proofs_insert_authenticated" ON storage.objects;
CREATE POLICY "apg_image_proofs_insert_authenticated"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (bucket_id = 'APG_image_proofs');

DROP POLICY IF EXISTS "apg_image_proofs_update_owner_or_admin" ON storage.objects;
CREATE POLICY "apg_image_proofs_update_owner_or_admin"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'APG_image_proofs'
    AND (
      owner = auth.uid()
      OR owner_id = (auth.uid())::text
      OR public.is_admin()
      OR public.is_cluster_head()
    )
  )
  WITH CHECK (bucket_id = 'APG_image_proofs');

DROP POLICY IF EXISTS "apg_image_proofs_delete_owner_or_admin" ON storage.objects;
CREATE POLICY "apg_image_proofs_delete_owner_or_admin"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'APG_image_proofs'
    AND (
      owner = auth.uid()
      OR owner_id = (auth.uid())::text
      OR public.is_admin()
      OR public.is_cluster_head()
    )
  );
