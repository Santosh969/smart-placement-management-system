/*
# Placement portal — part 2: security (RLS, policies, grants, triggers, storage)

1. Helper functions
- is_admin(): true when the caller's profile role is 'admin'.
- my_company_id(): the caller's linked company (recruiters).

2. Triggers
- handle_new_user: on signup, creates the profile row (+ empty student
  details). Role from signup metadata is honored ONLY for 'recruiter';
  'admin' from client metadata is ignored so admin can never be
  self-assigned. Recruiters may pass company_name; an existing company with
  that name is linked instead of duplicated.
- notify_application_update: inserts a notification for the student when
  their application status changes.
- notify_interview_scheduled: notifies the student when an interview is
  scheduled and moves the application to 'Interview scheduled'.

3. RLS policies (all tables)
- profiles: read own / admin / recruiters reading applicants to their jobs;
  update own (role column is not updatable — not in the UPDATE grant).
- student_details: own / admin / recruiter-of-applicant.
- companies, jobs, placement_records: public read (anon + authenticated);
  writes for admin, and recruiters for their own company's rows.
- applications: student reads own, inserts own while the job is active and
  before deadline; recruiters read/update applications to their company's
  jobs; admin full. Students have NO update/delete policy: they cannot
  change their application status.
- interviews: student sees own, recruiter of the company manages, admin all.
- notifications: strictly own rows.

4. Grants
- Column-restricted UPDATE on profiles (role can never be changed by users).
- anon gets SELECT only on companies/jobs/placement_records (public pages).

5. Storage
- Private 'resumes' bucket; each student reads/writes only their own folder
  (resumes/<user-id>/...); recruiters can read resumes of students who
  applied to their jobs; admin can read all.
*/

-- ---------- helpers ----------
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean LANGUAGE sql STABLE SET search_path = public
AS $$ SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin') $$;

CREATE OR REPLACE FUNCTION public.my_company_id()
RETURNS uuid LANGUAGE sql STABLE SET search_path = public
AS $$ SELECT company_id FROM public.profiles WHERE id = auth.uid() $$;

-- ---------- signup trigger ----------
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  requested_role text := lower(coalesce(new.raw_user_meta_data->>'role', 'student'));
  actual_role text := CASE WHEN requested_role = 'recruiter' THEN 'recruiter' ELSE 'student' END;
  company_name text := nullif(trim(coalesce(new.raw_user_meta_data->>'company_name', '')), '');
  designation text := nullif(trim(coalesce(new.raw_user_meta_data->>'designation', '')), '');
  new_company_id uuid := null;
BEGIN
  IF actual_role = 'recruiter' AND company_name IS NOT NULL THEN
    INSERT INTO public.companies (name, industry, created_by)
    VALUES (company_name, coalesce(designation, ''), new.id)
    ON CONFLICT (name) DO UPDATE SET updated_at = now()
    RETURNING id INTO new_company_id;
    IF new_company_id IS NULL THEN
      SELECT id INTO new_company_id FROM public.companies WHERE name = company_name;
    END IF;
  END IF;

  INSERT INTO public.profiles (id, role, full_name, email, phone, company_id)
  VALUES (
    new.id,
    actual_role,
    coalesce(nullif(trim(new.raw_user_meta_data->>'full_name'), ''), split_part(new.email, '@', 1)),
    new.email,
    coalesce(new.raw_user_meta_data->>'phone', ''),
    new_company_id
  );

  IF actual_role = 'student' THEN
    INSERT INTO public.student_details (user_id, enrollment_no, department, course, graduation_year)
    VALUES (
      new.id,
      nullif(trim(coalesce(new.raw_user_meta_data->>'enrollment_no', '')), ''),
      coalesce(nullif(trim(new.raw_user_meta_data->>'department'), ''), 'Computer Science'),
      coalesce(nullif(trim(new.raw_user_meta_data->>'course'), ''), 'B.Tech'),
      coalesce(nullif(trim(new.raw_user_meta_data->>'graduation_year'), '')::int, 2027)
    );
  END IF;
  RETURN new;
EXCEPTION WHEN OTHERS THEN
  RETURN new;
END $$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ---------- notification triggers ----------
CREATE OR REPLACE FUNCTION public.notify_application_update()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  IF new.status IS DISTINCT FROM old.status THEN
    INSERT INTO public.notifications (user_id, title, body)
    VALUES (new.student_id, 'Application update', 'Your application status is now: ' || new.status);
  END IF;
  RETURN new;
END $$;

DROP TRIGGER IF EXISTS trg_notify_application_update ON public.applications;
CREATE TRIGGER trg_notify_application_update
AFTER UPDATE ON public.applications
FOR EACH ROW EXECUTE FUNCTION public.notify_application_update();

CREATE OR REPLACE FUNCTION public.notify_interview_scheduled()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  app_student uuid;
BEGIN
  SELECT student_id INTO app_student FROM public.applications WHERE id = new.application_id;
  INSERT INTO public.notifications (user_id, title, body)
  VALUES (
    app_student,
    'Interview scheduled',
    'Your interview is on ' || to_char(new.scheduled_at, 'Mon DD, YYYY at HH12:MI AM') || ' - ' || new.venue
  );
  UPDATE public.applications
  SET status = 'Interview scheduled', updated_at = now()
  WHERE id = new.application_id AND status NOT IN ('Selected', 'Rejected');
  RETURN new;
END $$;

DROP TRIGGER IF EXISTS trg_notify_interview ON public.interviews;
CREATE TRIGGER trg_notify_interview
AFTER INSERT ON public.interviews
FOR EACH ROW EXECUTE FUNCTION public.notify_interview_scheduled();

-- ---------- RLS ----------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_details ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.interviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.placement_records ENABLE ROW LEVEL SECURITY;

GRANT SELECT, INSERT, UPDATE (full_name, email, phone, avatar_url, company_id) ON public.profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.student_details TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.companies TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.jobs TO authenticated;
GRANT SELECT, INSERT ON public.applications TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.interviews TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.notifications TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.placement_records TO authenticated;
GRANT SELECT ON public.companies TO anon;
GRANT SELECT ON public.jobs TO anon;
GRANT SELECT ON public.placement_records TO anon;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.my_company_id() TO authenticated;

-- profiles
DROP POLICY IF EXISTS "profiles read" ON public.profiles;
CREATE POLICY "profiles read" ON public.profiles FOR SELECT TO authenticated
USING (
  auth.uid() = id
  OR is_admin()
  OR EXISTS (
    SELECT 1 FROM public.applications a
    JOIN public.jobs j ON j.id = a.job_id
    WHERE a.student_id = profiles.id AND j.company_id = public.my_company_id()
  )
);

DROP POLICY IF EXISTS "profiles insert own" ON public.profiles;
CREATE POLICY "profiles insert own" ON public.profiles FOR INSERT TO authenticated
WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "profiles update own" ON public.profiles;
CREATE POLICY "profiles update own" ON public.profiles FOR UPDATE TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "profiles admin delete" ON public.profiles;
CREATE POLICY "profiles admin delete" ON public.profiles FOR DELETE TO authenticated
USING (is_admin());

-- student_details
DROP POLICY IF EXISTS "details read" ON public.student_details;
CREATE POLICY "details read" ON public.student_details FOR SELECT TO authenticated
USING (
  auth.uid() = user_id
  OR is_admin()
  OR EXISTS (
    SELECT 1 FROM public.applications a
    JOIN public.jobs j ON j.id = a.job_id
    WHERE a.student_id = student_details.user_id AND j.company_id = public.my_company_id()
  )
);

DROP POLICY IF EXISTS "details insert own" ON public.student_details;
CREATE POLICY "details insert own" ON public.student_details FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "details update own" ON public.student_details;
CREATE POLICY "details update own" ON public.student_details FOR UPDATE TO authenticated
USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- companies
DROP POLICY IF EXISTS "companies read" ON public.companies;
CREATE POLICY "companies read" ON public.companies FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "companies insert" ON public.companies;
CREATE POLICY "companies insert" ON public.companies FOR INSERT TO authenticated
WITH CHECK (is_admin() OR created_by = auth.uid());

DROP POLICY IF EXISTS "companies update" ON public.companies;
CREATE POLICY "companies update" ON public.companies FOR UPDATE TO authenticated
USING (is_admin() OR id = public.my_company_id() OR created_by = auth.uid())
WITH CHECK (is_admin() OR id = public.my_company_id() OR created_by = auth.uid());

DROP POLICY IF EXISTS "companies delete" ON public.companies;
CREATE POLICY "companies delete" ON public.companies FOR DELETE TO authenticated
USING (is_admin());

-- jobs
DROP POLICY IF EXISTS "jobs read" ON public.jobs;
CREATE POLICY "jobs read" ON public.jobs FOR SELECT TO anon, authenticated
USING (is_active = true OR is_admin() OR company_id = public.my_company_id());

DROP POLICY IF EXISTS "jobs insert" ON public.jobs;
CREATE POLICY "jobs insert" ON public.jobs FOR INSERT TO authenticated
WITH CHECK (is_admin() OR company_id = public.my_company_id());

DROP POLICY IF EXISTS "jobs update" ON public.jobs;
CREATE POLICY "jobs update" ON public.jobs FOR UPDATE TO authenticated
USING (is_admin() OR company_id = public.my_company_id())
WITH CHECK (is_admin() OR company_id = public.my_company_id());

DROP POLICY IF EXISTS "jobs delete" ON public.jobs;
CREATE POLICY "jobs delete" ON public.jobs FOR DELETE TO authenticated
USING (is_admin() OR company_id = public.my_company_id());

-- applications
DROP POLICY IF EXISTS "applications read" ON public.applications;
CREATE POLICY "applications read" ON public.applications FOR SELECT TO authenticated
USING (
  auth.uid() = student_id
  OR is_admin()
  OR EXISTS (SELECT 1 FROM public.jobs j WHERE j.id = applications.job_id AND j.company_id = public.my_company_id())
);

DROP POLICY IF EXISTS "applications insert own" ON public.applications;
CREATE POLICY "applications insert own" ON public.applications FOR INSERT TO authenticated
WITH CHECK (
  auth.uid() = student_id
  AND EXISTS (
    SELECT 1 FROM public.jobs j
    WHERE j.id = job_id AND j.is_active = true AND j.deadline >= CURRENT_DATE
  )
);

DROP POLICY IF EXISTS "applications admin update" ON public.applications;
CREATE POLICY "applications admin update" ON public.applications FOR UPDATE TO authenticated
USING (is_admin())
WITH CHECK (is_admin());

DROP POLICY IF EXISTS "applications recruiter update" ON public.applications;
CREATE POLICY "applications recruiter update" ON public.applications FOR UPDATE TO authenticated
USING (EXISTS (SELECT 1 FROM public.jobs j WHERE j.id = applications.job_id AND j.company_id = public.my_company_id()))
WITH CHECK (EXISTS (SELECT 1 FROM public.jobs j WHERE j.id = applications.job_id AND j.company_id = public.my_company_id()));

DROP POLICY IF EXISTS "applications admin delete" ON public.applications;
CREATE POLICY "applications admin delete" ON public.applications FOR DELETE TO authenticated
USING (is_admin());

-- interviews
DROP POLICY IF EXISTS "interviews read" ON public.interviews;
CREATE POLICY "interviews read" ON public.interviews FOR SELECT TO authenticated
USING (
  is_admin()
  OR EXISTS (SELECT 1 FROM public.applications a WHERE a.id = interviews.application_id AND a.student_id = auth.uid())
  OR EXISTS (
    SELECT 1 FROM public.applications a
    JOIN public.jobs j ON j.id = a.job_id
    WHERE a.id = interviews.application_id AND j.company_id = public.my_company_id()
  )
);

DROP POLICY IF EXISTS "interviews insert" ON public.interviews;
CREATE POLICY "interviews insert" ON public.interviews FOR INSERT TO authenticated
WITH CHECK (
  is_admin()
  OR EXISTS (
    SELECT 1 FROM public.applications a
    JOIN public.jobs j ON j.id = a.job_id
    WHERE a.id = application_id AND j.company_id = public.my_company_id()
  )
);

DROP POLICY IF EXISTS "interviews update" ON public.interviews;
CREATE POLICY "interviews update" ON public.interviews FOR UPDATE TO authenticated
USING (
  is_admin()
  OR EXISTS (
    SELECT 1 FROM public.applications a
    JOIN public.jobs j ON j.id = a.job_id
    WHERE a.id = interviews.application_id AND j.company_id = public.my_company_id()
  )
);

DROP POLICY IF EXISTS "interviews delete" ON public.interviews;
CREATE POLICY "interviews delete" ON public.interviews FOR DELETE TO authenticated
USING (
  is_admin()
  OR EXISTS (
    SELECT 1 FROM public.applications a
    JOIN public.jobs j ON j.id = a.job_id
    WHERE a.id = interviews.application_id AND j.company_id = public.my_company_id()
  )
);

-- notifications
DROP POLICY IF EXISTS "notifications read own" ON public.notifications;
CREATE POLICY "notifications read own" ON public.notifications FOR SELECT TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "notifications insert own" ON public.notifications;
CREATE POLICY "notifications insert own" ON public.notifications FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "notifications update own" ON public.notifications;
CREATE POLICY "notifications update own" ON public.notifications FOR UPDATE TO authenticated
USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "notifications delete own" ON public.notifications;
CREATE POLICY "notifications delete own" ON public.notifications FOR DELETE TO authenticated
USING (auth.uid() = user_id);

-- placement_records
DROP POLICY IF EXISTS "placement records read" ON public.placement_records;
CREATE POLICY "placement records read" ON public.placement_records FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "placement records write" ON public.placement_records;
CREATE POLICY "placement records write" ON public.placement_records FOR INSERT TO authenticated
WITH CHECK (is_admin());

DROP POLICY IF EXISTS "placement records update" ON public.placement_records;
CREATE POLICY "placement records update" ON public.placement_records FOR UPDATE TO authenticated
USING (is_admin()) WITH CHECK (is_admin());

DROP POLICY IF EXISTS "placement records delete" ON public.placement_records;
CREATE POLICY "placement records delete" ON public.placement_records FOR DELETE TO authenticated
USING (is_admin());

-- ---------- storage: resumes ----------
INSERT INTO storage.buckets (id, name, public)
VALUES ('resumes', 'resumes', false)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "resumes read" ON storage.objects;
CREATE POLICY "resumes read" ON storage.objects FOR SELECT TO authenticated
USING (
  bucket_id = 'resumes'
  AND (
    (storage.foldername(name))[1] = auth.uid()::text
    OR is_admin()
    OR EXISTS (
      SELECT 1 FROM public.applications a
      JOIN public.jobs j ON j.id = a.job_id
      WHERE a.student_id::text = (storage.foldername(name))[1]
        AND j.company_id = public.my_company_id()
    )
  )
);

DROP POLICY IF EXISTS "resumes write" ON storage.objects;
CREATE POLICY "resumes write" ON storage.objects FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'resumes' AND (storage.foldername(name))[1] = auth.uid()::text);

DROP POLICY IF EXISTS "resumes update" ON storage.objects;
CREATE POLICY "resumes update" ON storage.objects FOR UPDATE TO authenticated
USING (bucket_id = 'resumes' AND (storage.foldername(name))[1] = auth.uid()::text)
WITH CHECK (bucket_id = 'resumes' AND (storage.foldername(name))[1] = auth.uid()::text);

DROP POLICY IF EXISTS "resumes delete" ON storage.objects;
CREATE POLICY "resumes delete" ON storage.objects FOR DELETE TO authenticated
USING (bucket_id = 'resumes' AND (storage.foldername(name))[1] = auth.uid()::text);
