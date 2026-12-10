-- ============================================================
-- AdityaPrabhaGram — Survey 24-Section Canonical Sequence Migration (A to X)
-- Date: 2026-11-30
-- Reference: ADITYA PRABHA GRAM PROJECT - Survey App DEVELOPER IMPLEMENTATION & REVISION INSTRUCTIONS (24.11.2026)
--
-- Objective:
--   Consolidate the legacy structure into the approved 24-section sequence:
--     1.  SEC-A   : A: Respondent Details
--     2.  SEC-B1  : B1: Household Profile & Members
--     3.  SEC-C   : C: Household Assets (Land, Water, Machinery)
--     4.  SEC-D   : D: Agricultural Information & Cropping System
--     5.  SEC-E   : E: Livestock Inventory & Management
--     6.  SEC-F   : F: Climate Change
--     7.  SEC-G   : G: Organic and Natural Farming
--     8.  SEC-H   : H: Indigenous Technical Knowledge (ITK)
--     9.  SEC-I   : I: Processing & Value-Addition Interest
--     10. SEC-J   : J: Household Income Distribution
--     11. SEC-K   : K: Seasonality / Employment Calendar
--     12. SEC-L   : L: Marketing of Farm Produce
--     13. SEC-M   : M: Seed Production
--     14. SEC-N   : N: Access to Government Schemes & Services
--     15. SEC-O   : O: Access to Extension Services
--     16. SEC-P   : P: Financial Inclusion / Access
--     17. SEC-Q   : Q: Gender, Women & Youth Participation
--     18. SEC-R   : R: Major Household Expenditure
--     19. SEC-S   : S: Operational Gap
--     20. SEC-T   : T: Food Security & Nutrition
--     21. SEC-U   : U: Skill-Based Need Assessment & Training
--     22. SEC-V   : V: Border-Specific Constraints
--     23. SEC-W   : W: Household Priority Needs (Respondent's View)
--     24. SEC-X   : X: Enumerator Observation & Survey Closure
-- ============================================================

DO $$
DECLARE
    v_template_id UUID;
    v_sec_record RECORD;
BEGIN
    -- Locate primary survey template
    SELECT id INTO v_template_id
    FROM public.survey_templates
    WHERE is_active = true
    ORDER BY created_at ASC
    LIMIT 1;

    IF v_template_id IS NULL THEN
        SELECT id INTO v_template_id
        FROM public.survey_templates
        ORDER BY created_at ASC
        LIMIT 1;
    END IF;

    IF v_template_id IS NULL THEN
        RAISE NOTICE 'No survey template found. Skipping section restructuring.';
        RETURN;
    END IF;

    -- -------------------------------------------------------------
    -- STEP 0: Deduplicate any existing duplicate section records
    --         Safely reassign questions pointing to duplicate sections
    -- -------------------------------------------------------------
    WITH ranked_sections AS (
        SELECT id, template_id, section_code,
               ROW_NUMBER() OVER (PARTITION BY template_id, section_code ORDER BY is_active DESC, id ASC) as rn,
               FIRST_VALUE(id) OVER (PARTITION BY template_id, section_code ORDER BY is_active DESC, id ASC) as primary_id
        FROM public.survey_sections
        WHERE template_id = v_template_id
    )
    UPDATE public.survey_questions q
    SET section_id = r.primary_id
    FROM ranked_sections r
    WHERE q.section_id = r.id AND r.rn > 1;

    WITH duplicates AS (
        SELECT id,
               ROW_NUMBER() OVER (PARTITION BY template_id, section_code ORDER BY is_active DESC, id ASC) as rn
        FROM public.survey_sections
        WHERE template_id = v_template_id
    )
    DELETE FROM public.survey_sections
    WHERE id IN (SELECT id FROM duplicates WHERE rn > 1);

    -- Temporarily shift display_orders to avoid unique constraint collision
    UPDATE public.survey_sections
    SET display_order = display_order + 1000
    WHERE template_id = v_template_id;

    -- -------------------------------------------------------------
    -- STEP 1: Upsert / Normalize each of the 24 Canonical Sections
    -- -------------------------------------------------------------

    -- 1: SEC-A
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-A') THEN
        UPDATE public.survey_sections
        SET section_title = 'A: Respondent Details', display_order = 1, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-A';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-A', 'A: Respondent Details', 1, true);
    END IF;

    -- 2: SEC-B1 (Map from legacy SEC-B if present, else upsert)
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-B') 
       AND NOT EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-B1') THEN
        UPDATE public.survey_sections
        SET section_code = 'SEC-B1', section_title = 'B1: Household Profile & Members', display_order = 2, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-B';
    ELSIF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-B1') THEN
        UPDATE public.survey_sections
        SET section_title = 'B1: Household Profile & Members', display_order = 2, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-B1';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-B1', 'B1: Household Profile & Members', 2, true);
    END IF;

    -- 3: SEC-C
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-C') THEN
        UPDATE public.survey_sections
        SET section_title = 'C: Household Assets (Land, Water, Machinery)', display_order = 3, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-C';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-C', 'C: Household Assets (Land, Water, Machinery)', 3, true);
    END IF;

    -- 4: SEC-D
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-D') THEN
        UPDATE public.survey_sections
        SET section_title = 'D: Agricultural Information & Cropping System', display_order = 4, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-D';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-D', 'D: Agricultural Information & Cropping System', 4, true);
    END IF;

    -- 5: SEC-E: Livestock Inventory & Management (Map from legacy SEC-C10 if SEC-E not present)
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-C10')
       AND NOT EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-E') THEN
        UPDATE public.survey_sections
        SET section_code = 'SEC-E', section_title = 'E: Livestock Inventory & Management', display_order = 5, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-C10';
    ELSIF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-E') THEN
        UPDATE public.survey_sections
        SET section_title = 'E: Livestock Inventory & Management', display_order = 5, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-E';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-E', 'E: Livestock Inventory & Management', 5, true);
    END IF;

    -- 6: SEC-F: Climate Change
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-F') THEN
        UPDATE public.survey_sections
        SET section_title = 'F: Climate Change', display_order = 6, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-F';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-F', 'F: Climate Change', 6, true);
    END IF;

    -- 7: SEC-G: Organic and Natural Farming
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-G') THEN
        UPDATE public.survey_sections
        SET section_title = 'G: Organic and Natural Farming', display_order = 7, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-G';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-G', 'G: Organic and Natural Farming', 7, true);
    END IF;

    -- 8: SEC-H: Indigenous Technical Knowledge (ITK)
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-H') THEN
        UPDATE public.survey_sections
        SET section_title = 'H: Indigenous Technical Knowledge (ITK)', display_order = 8, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-H';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-H', 'H: Indigenous Technical Knowledge (ITK)', 8, true);
    END IF;

    -- 9: SEC-I: Processing & Value-Addition Interest
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-I') THEN
        UPDATE public.survey_sections
        SET section_title = 'I: Processing & Value-Addition Interest', display_order = 9, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-I';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-I', 'I: Processing & Value-Addition Interest', 9, true);
    END IF;

    -- 10: SEC-J: Household Income Distribution
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-J') THEN
        UPDATE public.survey_sections
        SET section_title = 'J: Household Income Distribution', display_order = 10, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-J';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-J', 'J: Household Income Distribution', 10, true);
    END IF;

    -- 11: SEC-K: Seasonality / Employment Calendar
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-K') THEN
        UPDATE public.survey_sections
        SET section_title = 'K: Seasonality / Employment Calendar', display_order = 11, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-K';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-K', 'K: Seasonality / Employment Calendar', 11, true);
    END IF;

    -- 12: SEC-L: Marketing of Farm Produce
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-L') THEN
        UPDATE public.survey_sections
        SET section_title = 'L: Marketing of Farm Produce', display_order = 12, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-L';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-L', 'L: Marketing of Farm Produce', 12, true);
    END IF;

    -- 13: SEC-M: Seed Production
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-M') THEN
        UPDATE public.survey_sections
        SET section_title = 'M: Seed Production', display_order = 13, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-M';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-M', 'M: Seed Production', 13, true);
    END IF;

    -- 14: SEC-N: Access to Government Schemes & Services
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-N') THEN
        UPDATE public.survey_sections
        SET section_title = 'N: Access to Government Schemes & Services', display_order = 14, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-N';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-N', 'N: Access to Government Schemes & Services', 14, true);
    END IF;

    -- 15: SEC-O: Access to Extension Services
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-O') THEN
        UPDATE public.survey_sections
        SET section_title = 'O: Access to Extension Services', display_order = 15, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-O';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-O', 'O: Access to Extension Services', 15, true);
    END IF;

    -- 16: SEC-P: Financial Inclusion / Access
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-P') THEN
        UPDATE public.survey_sections
        SET section_title = 'P: Financial Inclusion / Access', display_order = 16, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-P';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-P', 'P: Financial Inclusion / Access', 16, true);
    END IF;

    -- 17: SEC-Q: Gender, Women & Youth Participation
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-Q') THEN
        UPDATE public.survey_sections
        SET section_title = 'Q: Gender, Women & Youth Participation', display_order = 17, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-Q';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-Q', 'Q: Gender, Women & Youth Participation', 17, true);
    END IF;

    -- 18: SEC-R: Major Household Expenditure
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-R') THEN
        UPDATE public.survey_sections
        SET section_title = 'R: Major Household Expenditure', display_order = 18, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-R';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-R', 'R: Major Household Expenditure', 18, true);
    END IF;

    -- 19: SEC-S: Operational Gap
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-S') THEN
        UPDATE public.survey_sections
        SET section_title = 'S: Operational Gap', display_order = 19, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-S';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-S', 'S: Operational Gap', 19, true);
    END IF;

    -- 20: SEC-T: Food Security & Nutrition
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-T') THEN
        UPDATE public.survey_sections
        SET section_title = 'T: Food Security & Nutrition', display_order = 20, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-T';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-T', 'T: Food Security & Nutrition', 20, true);
    END IF;

    -- 21: SEC-U: Skill-Based Need Assessment & Training
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-U') THEN
        UPDATE public.survey_sections
        SET section_title = 'U: Skill-Based Need Assessment & Training', display_order = 21, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-U';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-U', 'U: Skill-Based Need Assessment & Training', 21, true);
    END IF;

    -- 22: SEC-V: Border-Specific Constraints
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-V') THEN
        UPDATE public.survey_sections
        SET section_title = 'V: Border-Specific Constraints', display_order = 22, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-V';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-V', 'V: Border-Specific Constraints', 22, true);
    END IF;

    -- 23: SEC-W: Household Priority Needs (Respondent's View)
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-W') THEN
        UPDATE public.survey_sections
        SET section_title = 'W: Household Priority Needs (Respondent''s View)', display_order = 23, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-W';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-W', 'W: Household Priority Needs (Respondent''s View)', 23, true);
    END IF;

    -- 24: SEC-X: Enumerator Observation & Survey Closure
    IF EXISTS (SELECT 1 FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-X') THEN
        UPDATE public.survey_sections
        SET section_title = 'X: Enumerator Observation & Survey Closure', display_order = 24, is_active = true
        WHERE template_id = v_template_id AND section_code = 'SEC-X';
    ELSE
        INSERT INTO public.survey_sections (template_id, section_code, section_title, display_order, is_active)
        VALUES (v_template_id, 'SEC-X', 'X: Enumerator Observation & Survey Closure', 24, true);
    END IF;

    -- Deactivate any remaining legacy sub-sections outside the canonical 24
    UPDATE public.survey_sections
    SET is_active = false
    WHERE template_id = v_template_id
      AND section_code NOT IN (
        'SEC-A', 'SEC-B1', 'SEC-C', 'SEC-D', 'SEC-E', 'SEC-F',
        'SEC-G', 'SEC-H', 'SEC-I', 'SEC-J', 'SEC-K', 'SEC-L',
        'SEC-M', 'SEC-N', 'SEC-O', 'SEC-P', 'SEC-Q', 'SEC-R',
        'SEC-S', 'SEC-T', 'SEC-U', 'SEC-V', 'SEC-W', 'SEC-X'
      );

    -- -------------------------------------------------------------
    -- STEP 2: Remap Questions to Canonical Sections Safely (with LIMIT 1)
    -- -------------------------------------------------------------

    -- A: Respondent Details (link questions previously in old SEC-A / A)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-A' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND (section_code = 'A' OR display_order = 1001))
       OR (question_code LIKE 'A-%' OR question_code LIKE 'Q-A-%' OR question_code LIKE 'Q-BASIC-%');

    -- B1: Household Profile & Members (link questions previously in old SEC-B / B / B2 / B3)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-B1' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND (section_code IN ('B', 'SEC-B', 'SEC-B2', 'SEC-B3') OR display_order = 1002))
       OR (question_code LIKE 'B-%' OR question_code LIKE 'Q-B-%' OR question_code LIKE 'Q-B2-%' OR question_code LIKE 'Q-B3-%');

    -- C: Household Assets (link questions previously in old SEC-C / C)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-C' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND (section_code = 'C' OR display_order = 1003))
       OR ((question_code LIKE 'C-%' OR question_code LIKE 'Q-C-%') AND question_code NOT LIKE '%LIVESTOCK%' AND question_code NOT LIKE '%C10%');

    -- D: Agricultural Information (link questions previously in old SEC-D / D / E_crop / F3_weed)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-D' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND (section_code IN ('D', 'E', 'SEC-F3') OR display_order IN (1004, 1005, 1007)))
       OR (question_code LIKE 'D-%' OR question_code LIKE 'Q-D-%' OR question_code LIKE 'F3-%' OR question_code LIKE 'Q-F3-%' OR question_code LIKE '%PEST%CROP%');

    -- E: Livestock Inventory & Management (link questions previously in old C10 / F_livestock)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-E' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND (section_code IN ('C10', 'SEC-C10', 'F') OR display_order = 1006))
       OR (question_code LIKE 'E-%' OR question_code LIKE 'Q-E-%' OR question_code LIKE 'C10-%' OR question_code LIKE 'Q-C10-%' OR question_code LIKE '%PEST%LIVESTOCK%');

    -- F: Climate Change (link questions previously in old SEC-G)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-F' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-G')
       OR (question_code LIKE 'G-%' OR question_code LIKE 'Q-G-%');

    -- G: Organic and Natural Farming (link questions previously in old SEC-H)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-G' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-H')
       OR (question_code LIKE 'H-%' OR question_code LIKE 'Q-H-%');

    -- H: Indigenous Technical Knowledge (ITK) (link questions previously in old SEC-I)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-H' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-I')
       OR (question_code LIKE 'I-%' OR question_code LIKE 'Q-I-%' OR question_code LIKE '%ITK%');

    -- J: Household Income Distribution (link questions previously in old SEC-K)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-J' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-K')
       OR (question_code LIKE 'K-%' OR question_code LIKE 'Q-K-%');

    -- L: Marketing of Farm Produce (link questions previously in old SEC-M)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-L' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-M')
       OR (question_code LIKE 'M-%' OR question_code LIKE 'Q-M-%');

    -- M: Seed Production (link questions previously in old SEC-N)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-M' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-N')
       OR (question_code LIKE 'N-%' OR question_code LIKE 'Q-N-%' OR question_code LIKE '%SEED%');

    -- N: Access to Government Schemes & Services (link questions previously in old SEC-O)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-N' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-O')
       OR (question_code LIKE 'O-%' OR question_code LIKE 'Q-O-%' OR question_code LIKE '%SCHEME%');

    -- O: Access to Extension Services (link questions previously in old SEC-P)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-O' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-P')
       OR (question_code LIKE 'P-%' OR question_code LIKE 'Q-P-%' OR question_code LIKE '%EXT%');

    -- P: Financial Inclusion / Access (link questions previously in old SEC-Q)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-P' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-Q')
       OR (question_code LIKE 'Q-%' OR question_code LIKE 'Q-Q-%' OR question_code LIKE '%FIN%');

    -- Q: Gender, Women & Youth Participation (link questions previously in old SEC-R & SEC-T)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-Q' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code IN ('SEC-R', 'SEC-T'))
       OR (question_code LIKE 'R-%' OR question_code LIKE 'T-%' OR question_code LIKE 'Q-R-%' OR question_code LIKE 'Q-T-%' OR question_code LIKE '%GENDER%');

    -- R: Major Household Expenditure (link questions previously in old SEC-S)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-R' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-S')
       OR (question_code LIKE 'S-%' OR question_code LIKE 'Q-S-%' OR question_code LIKE '%EXPENDITURE%');

    -- S: Operational Gap (link questions previously in old SEC-U)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-S' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-U')
       OR (question_code LIKE 'U-%' OR question_code LIKE 'Q-U-%' OR question_code LIKE '%OPERATIONAL%');

    -- T: Food Security & Nutrition (link questions previously in old SEC-V)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-T' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-V')
       OR (question_code LIKE 'V-%' OR question_code LIKE 'Q-V-%' OR question_code LIKE '%FOOD%');

    -- U: Skill-Based Need Assessment & Training (link questions previously in old SEC-W / SEC-P2)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-U' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code IN ('SEC-W', 'SEC-P2'))
       OR (question_code LIKE 'W-%' OR question_code LIKE 'P2-%' OR question_code LIKE 'Q-W-%' OR question_code LIKE '%TRAIN%');

    -- V: Border-Specific Constraints (link questions previously in old SEC-X)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-V' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-X')
       OR (question_code LIKE 'X-%' OR question_code LIKE 'Q-X-%' OR question_code LIKE '%BORDER%');

    -- W: Household Priority Needs (Respondent's View) (link questions previously in old SEC-Y)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-W' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-Y')
       OR (question_code LIKE 'Y-%' OR question_code LIKE 'Q-Y-%' OR question_code LIKE '%PRIORITY%');

    -- X: Enumerator Observation & Survey Closure (link questions previously in old SEC-Z)
    UPDATE public.survey_questions
    SET section_id = (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-X' AND is_active = true ORDER BY id ASC LIMIT 1)
    WHERE section_id IN (SELECT id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-Z')
       OR (question_code LIKE 'Z-%' OR question_code LIKE 'Q-Z-%' OR question_code LIKE '%OBSERVATION%');

    -- -------------------------------------------------------------
    -- STEP 3: Seed Canonical Section I Questions & Options
    -- -------------------------------------------------------------
    DECLARE
        v_sec_i_id UUID;
        v_q_i1 UUID := gen_random_uuid();
        v_q_i2 UUID := gen_random_uuid();
        v_q_i3 UUID := gen_random_uuid();
        v_q_i4 UUID := gen_random_uuid();
    BEGIN
        SELECT id INTO v_sec_i_id
        FROM public.survey_sections
        WHERE template_id = v_template_id AND section_code = 'SEC-I' AND is_active = true
        ORDER BY id ASC
        LIMIT 1;

        IF v_sec_i_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.survey_questions WHERE section_id = v_sec_i_id) THEN
            -- I1: Interest in processing
            INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, help_text, is_active)
            VALUES (v_q_i1, v_sec_i_id, 'I-01', 'Are you interested in processing or value addition of your farm/forest/livestock produce?', 'single_choice'::public.question_type, true, 1, 'Select one option', true);

            INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active)
            VALUES
                (gen_random_uuid(), v_q_i1, 'Yes', 'yes', 1, true),
                (gen_random_uuid(), v_q_i1, 'No', 'no', 2, true),
                (gen_random_uuid(), v_q_i1, 'Not sure', 'not_sure', 3, true);

            -- I2: Products to make
            INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, help_text, is_active)
            VALUES (v_q_i2, v_sec_i_id, 'I-02', 'Which products would your household like to make / process?', 'multiple_choice'::public.question_type, false, 2, 'Select all that apply', true);

            INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active)
            VALUES
                (gen_random_uuid(), v_q_i2, 'Large cardamom curing / drying', 'cardamom_drying', 1, true),
                (gen_random_uuid(), v_q_i2, 'Ginger processing / washing / powdering', 'ginger_processing', 2, true),
                (gen_random_uuid(), v_q_i2, 'Turmeric processing / powdering', 'turmeric_powdering', 3, true),
                (gen_random_uuid(), v_q_i2, 'Fermented vegetables (Gundruk, Sinki, Kinema)', 'fermented_vegetables', 4, true),
                (gen_random_uuid(), v_q_i2, 'Dairy products (Chhurpi, Ghee, Butter, Paneer)', 'dairy_products', 5, true),
                (gen_random_uuid(), v_q_i2, 'Fruit juices, jams, pickles and squashes', 'fruits_pickles', 6, true),
                (gen_random_uuid(), v_q_i2, 'Honey processing & bottling', 'honey_processing', 7, true),
                (gen_random_uuid(), v_q_i2, 'Other (specify)', 'other', 8, true);

            -- I3: Facility preference
            INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, help_text, is_active)
            VALUES (v_q_i3, v_sec_i_id, 'I-03', 'Preferred processing facility model', 'single_choice'::public.question_type, false, 3, 'Select preferred facility level', true);

            INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active)
            VALUES
                (gen_random_uuid(), v_q_i3, 'Own household level', 'own_household', 1, true),
                (gen_random_uuid(), v_q_i3, 'Common Facility Centre / Community level', 'community_cfc', 2, true),
                (gen_random_uuid(), v_q_i3, 'SHG / FPO managed unit', 'shg_fpo_unit', 3, true),
                (gen_random_uuid(), v_q_i3, 'Cooperative unit', 'cooperative_unit', 4, true),
                (gen_random_uuid(), v_q_i3, 'Other', 'other', 5, true);

            -- I4: Support required
            INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, help_text, is_active)
            VALUES (v_q_i4, v_sec_i_id, 'I-04', 'What support is required for processing / value-addition?', 'multiple_choice'::public.question_type, false, 4, 'Select all that apply', true);

            INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active)
            VALUES
                (gen_random_uuid(), v_q_i4, 'Skill development & processing training', 'training', 1, true),
                (gen_random_uuid(), v_q_i4, 'Machinery & processing equipment subsidy', 'machinery_subsidy', 2, true),
                (gen_random_uuid(), v_q_i4, 'Packaging, labeling & branding support', 'packaging_branding', 3, true),
                (gen_random_uuid(), v_q_i4, 'FSSAI / organic certification assistance', 'certification', 4, true),
                (gen_random_uuid(), v_q_i4, 'Market linkages & direct selling channels', 'market_linkages', 5, true),
                (gen_random_uuid(), v_q_i4, 'Working capital / micro-credit access', 'credit_capital', 6, true),
                (gen_random_uuid(), v_q_i4, 'Other (specify)', 'other', 7, true);
        END IF;
    END;

    RAISE NOTICE 'APG Survey canonical 24-section migration (A to X) applied successfully without duplicates.';
END $$;
