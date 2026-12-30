-- Seed new clusters from the latest APG master sheet (non-destructive)
INSERT INTO public.clusters (cluster_code, cluster_name, district, state, is_active)
SELECT v.cluster_code, v.cluster_name, v.district, v.state, true
FROM (
  VALUES
    ('SINGA', 'Singa', 'Upper Siang', 'Arunachal Pradesh'),
    ('PALLING', 'Palling', 'Upper Siang', 'Arunachal Pradesh'),
    ('DAMBUEN', 'Dambuen', 'Dibang Valley', 'Arunachal Pradesh'),
    ('KRONLI', 'Kronli (Arzoo Circle)', 'Dibang Valley', 'Arunachal Pradesh'),
    ('MIPI', 'Mipi', 'Dibang Valley', 'Arunachal Pradesh'),
    ('ETALIN', 'Etalin', 'Dibang Valley', 'Arunachal Pradesh'),
    ('ANINI', 'Anini', 'Dibang Valley', 'Arunachal Pradesh'),
    ('SORENG', 'Soreng', 'Soreng', 'Sikkim'),
    ('RUMBUK', 'Rumbuk', 'Soreng', 'Sikkim'),
    ('OKHREY', 'Okhrey', 'Soreng', 'Sikkim')
) AS v(cluster_code, cluster_name, district, state)
WHERE NOT EXISTS (
  SELECT 1 FROM public.clusters c
  WHERE LOWER(c.cluster_name) = LOWER(v.cluster_name)
     OR LOWER(c.cluster_code) = LOWER(v.cluster_code)
);
