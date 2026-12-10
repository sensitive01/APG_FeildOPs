-- ============================================================================
-- APG Survey App: Complete Sections F, G, I, M, O, P, S per 24.11.2026 Spec
-- ============================================================================

DO $$
DECLARE
    v_template_id UUID;
    v_sec_f_id UUID;
    v_sec_g_id UUID;
    v_sec_i_id UUID;
    v_sec_m_id UUID;
    v_sec_o_id UUID;
    v_sec_p_id UUID;
    v_sec_s_id UUID;

    v_q_f1 UUID := gen_random_uuid();
    v_q_f2 UUID := gen_random_uuid();
    v_q_f4 UUID := gen_random_uuid();
    v_q_f5 UUID := gen_random_uuid();
    v_q_f7 UUID := gen_random_uuid();
    v_q_f8 UUID := gen_random_uuid();

    v_q_g1 UUID := gen_random_uuid();
    v_q_g2 UUID := gen_random_uuid();
    v_q_g3 UUID := gen_random_uuid();
    v_q_g4 UUID := gen_random_uuid();
    v_q_g5 UUID := gen_random_uuid();

    v_q_i1_id UUID;

    v_q_m1 UUID := gen_random_uuid();
    v_q_m2 UUID := gen_random_uuid();
    v_q_m3 UUID := gen_random_uuid();
    v_q_m4 UUID := gen_random_uuid();
BEGIN
    SELECT id INTO v_template_id FROM public.survey_templates ORDER BY created_at DESC LIMIT 1;
    IF v_template_id IS NULL THEN
        RETURN;
    END IF;

    SELECT id INTO v_sec_f_id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-F' AND is_active = true LIMIT 1;
    SELECT id INTO v_sec_g_id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-G' AND is_active = true LIMIT 1;
    SELECT id INTO v_sec_i_id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-I' AND is_active = true LIMIT 1;
    SELECT id INTO v_sec_m_id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-M' AND is_active = true LIMIT 1;
    SELECT id INTO v_sec_o_id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-O' AND is_active = true LIMIT 1;
    SELECT id INTO v_sec_p_id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-P' AND is_active = true LIMIT 1;
    SELECT id INTO v_sec_s_id FROM public.survey_sections WHERE template_id = v_template_id AND section_code = 'SEC-S' AND is_active = true LIMIT 1;

    -- ------------------------------------------------------------------------
    -- 1. SECTION F: Climate Change (F1, F2, F4, F5, F7, F8; deprecate F3/F6)
    -- ------------------------------------------------------------------------
    IF v_sec_f_id IS NOT NULL THEN
        UPDATE public.survey_questions
        SET is_active = false
        WHERE section_id = v_sec_f_id
          AND question_code IN ('F-03', 'F3', 'F-06', 'F6', 'G-03', 'Q-G-03', 'Q-G-06');

        IF NOT EXISTS (SELECT 1 FROM public.survey_questions WHERE section_id = v_sec_f_id AND question_code = 'F-01' AND is_active = true) THEN
            INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
            VALUES (v_q_f1, v_sec_f_id, 'F-01', 'Have you observed changes in climate over the last 10–15 years?', 'single_choice'::public.question_type, false, 1, true);
            INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
            (gen_random_uuid(), v_q_f1, 'Yes', 'Yes', 1, true),
            (gen_random_uuid(), v_q_f1, 'No', 'No', 2, true),
            (gen_random_uuid(), v_q_f1, 'Not sure', 'Not sure', 3, true);

            INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, conditional_on_question_id, conditional_on_value, is_active)
            VALUES (v_q_f4, v_sec_f_id, 'F-04', 'What climatic changes have you observed?', 'multiple_choice'::public.question_type, false, 2, v_q_f1, 'Yes', true);
            INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
            (gen_random_uuid(), v_q_f4, 'Increase in temperature', 'Increase in temperature', 1, true),
            (gen_random_uuid(), v_q_f4, 'Irregular rainfall', 'Irregular rainfall', 2, true),
            (gen_random_uuid(), v_q_f4, 'Delayed onset of monsoon', 'Delayed onset of monsoon', 3, true),
            (gen_random_uuid(), v_q_f4, 'Increase in drought / flood events', 'Increase in drought / flood events', 4, true),
            (gen_random_uuid(), v_q_f4, 'Early withdrawal of rainfall', 'Early withdrawal of rainfall', 5, true),
            (gen_random_uuid(), v_q_f4, 'Other (specify)', 'Other', 6, true);

            INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
            VALUES (v_q_f2, v_sec_f_id, 'F-02', 'Have you experienced crop loss due to climatic factors?', 'single_choice'::public.question_type, false, 3, true);
            INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
            (gen_random_uuid(), v_q_f2, 'Yes', 'Yes', 1, true),
            (gen_random_uuid(), v_q_f2, 'No', 'No', 2, true),
            (gen_random_uuid(), v_q_f2, 'Not sure', 'Not sure', 3, true);

            INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, conditional_on_question_id, conditional_on_value, is_active)
            VALUES (v_q_f5, v_sec_f_id, 'F-05', 'Type of impacts experienced due to climatic factors', 'multiple_choice'::public.question_type, false, 4, v_q_f2, 'Yes', true);
            INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
            (gen_random_uuid(), v_q_f5, 'Reduced yield', 'Reduced yield', 1, true),
            (gen_random_uuid(), v_q_f5, 'Crop failure', 'Crop failure', 2, true),
            (gen_random_uuid(), v_q_f5, 'Increased pest/disease incidence', 'Increased pest/disease incidence', 3, true),
            (gen_random_uuid(), v_q_f5, 'Soil moisture loss', 'Soil moisture loss', 4, true),
            (gen_random_uuid(), v_q_f5, 'Water scarcity', 'Water scarcity', 5, true),
            (gen_random_uuid(), v_q_f5, 'Other (specify)', 'Other', 6, true);

            INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
            VALUES (v_q_f7, v_sec_f_id, 'F-07', 'Have you adopted any practices to cope with climate change?', 'single_choice'::public.question_type, false, 5, true);
            INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
            (gen_random_uuid(), v_q_f7, 'Yes', 'Yes', 1, true),
            (gen_random_uuid(), v_q_f7, 'No', 'No', 2, true);

            INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, conditional_on_question_id, conditional_on_value, is_active)
            VALUES (v_q_f8, v_sec_f_id, 'F-08', 'Adaptation strategies used', 'multiple_choice'::public.question_type, false, 6, v_q_f7, 'Yes', true);
            INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
            (gen_random_uuid(), v_q_f8, 'Improved / drought-tolerant varieties', 'Improved / drought-tolerant varieties', 1, true),
            (gen_random_uuid(), v_q_f8, 'Crop diversification', 'Crop diversification', 2, true),
            (gen_random_uuid(), v_q_f8, 'Change in sowing dates', 'Change in sowing dates', 3, true),
            (gen_random_uuid(), v_q_f8, 'Water conservation', 'Water conservation', 4, true),
            (gen_random_uuid(), v_q_f8, 'Agroforestry', 'Agroforestry', 5, true),
            (gen_random_uuid(), v_q_f8, 'Soil moisture conservation (mulching, biochar etc.)', 'Soil moisture conservation (mulching, biochar etc.)', 6, true),
            (gen_random_uuid(), v_q_f8, 'Other (specify)', 'Other', 7, true);
        END IF;
    END IF;

    -- ------------------------------------------------------------------------
    -- 2. SECTION G: Organic and Natural Farming (G1–G5)
    -- ------------------------------------------------------------------------
    IF v_sec_g_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.survey_questions WHERE section_id = v_sec_g_id AND question_code = 'G-01' AND is_active = true) THEN
        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
        VALUES (v_q_g1, v_sec_g_id, 'G-01', 'Have you heard about organic / natural farming practices before?', 'single_choice'::public.question_type, false, 1, true);
        INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
        (gen_random_uuid(), v_q_g1, 'Yes, practicing', 'Yes, practicing', 1, true),
        (gen_random_uuid(), v_q_g1, 'Yes, heard about', 'Yes, heard about', 2, true),
        (gen_random_uuid(), v_q_g1, 'Not aware exactly', 'Not aware exactly', 3, true);

        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
        VALUES (v_q_g2, v_sec_g_id, 'G-02', 'What do you understand by organic farming?', 'single_choice'::public.question_type, false, 2, true);
        INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
        (gen_random_uuid(), v_q_g2, 'Farming without chemicals', 'Farming without chemicals', 1, true),
        (gen_random_uuid(), v_q_g2, 'Use of natural inputs', 'Use of natural inputs', 2, true),
        (gen_random_uuid(), v_q_g2, 'Traditional farming', 'Traditional farming', 3, true),
        (gen_random_uuid(), v_q_g2, 'Not sure', 'Not sure', 4, true),
        (gen_random_uuid(), v_q_g2, 'Other (specify)', 'Other', 5, true);

        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
        VALUES (v_q_g3, v_sec_g_id, 'G-03', 'Which organic inputs / practices do you use on your farm?', 'multiple_choice'::public.question_type, false, 3, true);
        INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
        (gen_random_uuid(), v_q_g3, 'FYM or Compost', 'FYM or Compost', 1, true),
        (gen_random_uuid(), v_q_g3, 'Vermicompost', 'Vermicompost', 2, true),
        (gen_random_uuid(), v_q_g3, 'Bio-fertilizers', 'Bio-fertilizers', 3, true),
        (gen_random_uuid(), v_q_g3, 'Jeevamrit', 'Jeevamrit', 4, true),
        (gen_random_uuid(), v_q_g3, 'Green manure', 'Green manure', 5, true),
        (gen_random_uuid(), v_q_g3, 'Crop residues / Mulching', 'Crop residues / Mulching', 6, true),
        (gen_random_uuid(), v_q_g3, 'Crop rotation', 'Crop rotation', 7, true),
        (gen_random_uuid(), v_q_g3, 'Other (specify)', 'Other', 8, true);

        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
        VALUES (v_q_g4, v_sec_g_id, 'G-04', 'Are you aware of organic certification?', 'single_choice'::public.question_type, false, 4, true);
        INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
        (gen_random_uuid(), v_q_g4, 'Yes', 'Yes', 1, true),
        (gen_random_uuid(), v_q_g4, 'No', 'No', 2, true);

        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
        VALUES (v_q_g5, v_sec_g_id, 'G-05', 'Are you registered as an organic / natural farmer?', 'single_choice'::public.question_type, false, 5, true);
        INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
        (gen_random_uuid(), v_q_g5, 'Yes - Obtained', 'Yes - Obtained', 1, true),
        (gen_random_uuid(), v_q_g5, 'Applied / Pending', 'Applied / Pending', 2, true),
        (gen_random_uuid(), v_q_g5, 'No - Interested in registration support', 'No - Interested', 3, true),
        (gen_random_uuid(), v_q_g5, 'No - Not interested', 'No - Not interested', 4, true),
        (gen_random_uuid(), v_q_g5, 'Not sure', 'Not sure', 5, true);
    END IF;

    -- ------------------------------------------------------------------------
    -- 3. SECTION I: Wire conditionals on I-02..I-04 -> I-01 = Yes
    -- ------------------------------------------------------------------------
    IF v_sec_i_id IS NOT NULL THEN
        SELECT id INTO v_q_i1_id FROM public.survey_questions WHERE section_id = v_sec_i_id AND question_code = 'I-01' LIMIT 1;
        IF v_q_i1_id IS NOT NULL THEN
            UPDATE public.survey_questions
            SET conditional_on_question_id = v_q_i1_id,
                conditional_on_value = 'Yes'
            WHERE section_id = v_sec_i_id
              AND question_code IN ('I-02', 'I-03', 'I-04')
              AND conditional_on_question_id IS NULL;
        END IF;
    END IF;

    -- ------------------------------------------------------------------------
    -- 4. SECTION M: Seed Production (M1–M4)
    -- ------------------------------------------------------------------------
    IF v_sec_m_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.survey_questions WHERE section_id = v_sec_m_id AND question_code = 'M-01' AND is_active = true) THEN
        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
        VALUES (v_q_m1, v_sec_m_id, 'M-01', 'Do you produce or sell seed as an enterprise?', 'single_choice'::public.question_type, false, 1, true);
        INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
        (gen_random_uuid(), v_q_m1, 'Yes', 'Yes', 1, true),
        (gen_random_uuid(), v_q_m1, 'No', 'No', 2, true);

        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, conditional_on_question_id, conditional_on_value, is_active)
        VALUES (v_q_m2, v_sec_m_id, 'M-02', 'Specify crops/varieties produced and channels through which you sell seed (direct to farmers, govt depts, FPO, local market)', 'text'::public.question_type, false, 2, v_q_m1, 'Yes', true);

        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, conditional_on_question_id, conditional_on_value, is_active)
        VALUES (v_q_m3, v_sec_m_id, 'M-03', 'Have you received training on seed production?', 'single_choice'::public.question_type, false, 3, v_q_m1, 'Yes', true);
        INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
        (gen_random_uuid(), v_q_m3, 'Yes', 'Yes', 1, true),
        (gen_random_uuid(), v_q_m3, 'No', 'No', 2, true);

        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, conditional_on_question_id, conditional_on_value, is_active)
        VALUES (v_q_m4, v_sec_m_id, 'M-04', 'Are you interested in taking training on seed production?', 'single_choice'::public.question_type, false, 4, v_q_m1, 'Yes', true);
        INSERT INTO public.survey_question_options (id, question_id, option_text, option_value, display_order, is_active) VALUES
        (gen_random_uuid(), v_q_m4, 'Yes', 'Yes', 1, true),
        (gen_random_uuid(), v_q_m4, 'No', 'No', 2, true),
        (gen_random_uuid(), v_q_m4, 'Not sure', 'Not sure', 3, true);
    END IF;

    -- ------------------------------------------------------------------------
    -- 5. Ensure Anchor Questions exist for Sections O, P, S so Flutter widgets load
    -- ------------------------------------------------------------------------
    IF v_sec_o_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.survey_questions WHERE section_id = v_sec_o_id AND is_active = true) THEN
        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
        VALUES (gen_random_uuid(), v_sec_o_id, 'O-01', 'Access to Extension Services & Digital Connectivity', 'text'::public.question_type, false, 1, true);
    END IF;

    IF v_sec_p_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.survey_questions WHERE section_id = v_sec_p_id AND is_active = true) THEN
        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
        VALUES (gen_random_uuid(), v_sec_p_id, 'P-01', 'Financial Inclusion & Access', 'text'::public.question_type, false, 1, true);
    END IF;

    IF v_sec_s_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.survey_questions WHERE section_id = v_sec_s_id AND is_active = true) THEN
        INSERT INTO public.survey_questions (id, section_id, question_code, question_text, question_type, required, display_order, is_active)
        VALUES (gen_random_uuid(), v_sec_s_id, 'S-01', 'Operational Gaps & Constraints', 'text'::public.question_type, false, 1, true);
    END IF;
END $$;
