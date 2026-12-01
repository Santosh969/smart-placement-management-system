-- ============================================================
-- Smart Placement Management System — schema, security, seed
-- ============================================================

-- ---------- helpers ----------
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean LANGUAGE sql STABLE SET search_path = public
AS $$ SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin') $$;

CREATE OR REPLACE FUNCTION public.my_company_id()
RETURNS uuid LANGUAGE sql STABLE SET search_path = public
AS $$ SELECT company_id FROM public.profiles WHERE id = auth.uid() $$;

-- ---------- tables ----------
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role text NOT NULL DEFAULT 'student' CHECK (role IN ('student','admin','recruiter')),
  full_name text NOT NULL DEFAULT '',
  email text NOT NULL DEFAULT '',
  phone text DEFAULT '',
  avatar_url text,
  company_id uuid REFERENCES public.companies(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.student_details (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  enrollment_no text UNIQUE,
  college text DEFAULT 'National Institute of Technology, Bhopal',
  department text DEFAULT 'Computer Science',
  branch text DEFAULT 'Computer Science',
  course text DEFAULT 'B.Tech',
  graduation_year int DEFAULT 2027,
  cgpa numeric(4,2) DEFAULT 0,
  tenth_pct numeric(5,2) DEFAULT 0,
  twelfth_pct numeric(5,2) DEFAULT 0,
  diploma_pct numeric(5,2),
  backlogs int DEFAULT 0,
  skills text DEFAULT '',
  certifications text DEFAULT '',
  projects text DEFAULT '',
  linkedin_url text DEFAULT '',
  github_url text DEFAULT '',
  resume_path text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.companies (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  industry text DEFAULT '',
  location text DEFAULT '',
  website text DEFAULT '',
  logo_url text,
  hr_name text DEFAULT '',
  hr_email text DEFAULT '',
  hr_phone text DEFAULT '',
  description text DEFAULT '',
  created_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.jobs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text DEFAULT '',
  job_type text NOT NULL DEFAULT 'Full-time' CHECK (job_type IN ('Full-time','Internship')),
  salary text DEFAULT '',
  location text DEFAULT '',
  min_cgpa numeric(4,2) DEFAULT 0,
  min_tenth numeric(5,2) DEFAULT 0,
  min_twelfth numeric(5,2) DEFAULT 0,
  max_backlogs int DEFAULT 0,
  eligible_branches text[] DEFAULT NULL,
  graduation_year int,
  required_skills text[] DEFAULT '{}',
  deadline date NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  posted_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.applications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.jobs(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  status text NOT NULL DEFAULT 'Applied'
    CHECK (status IN ('Applied','Under review','Shortlisted','Interview scheduled','Selected','Rejected')),
  applied_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (job_id, student_id)
);

CREATE TABLE IF NOT EXISTS public.interviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  application_id uuid NOT NULL REFERENCES public.applications(id) ON DELETE CASCADE,
  scheduled_at timestamptz NOT NULL,
  interview_type text DEFAULT 'Technical interview',
  venue text DEFAULT 'Online',
  instructions text DEFAULT '',
  created_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  body text DEFAULT '',
  is_read boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.placement_records (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  student_name text NOT NULL,
  company_name text NOT NULL,
  job_title text DEFAULT '',
  package_lpa numeric(6,2) NOT NULL DEFAULT 0,
  department text DEFAULT '',
  graduation_year int NOT NULL DEFAULT 2027,
  placed_on date NOT NULL DEFAULT CURRENT_DATE,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ---------- indexes ----------
CREATE INDEX IF NOT EXISTS idx_jobs_company ON public.jobs(company_id);
CREATE INDEX IF NOT EXISTS idx_jobs_active ON public.jobs(is_active);
CREATE INDEX IF NOT EXISTS idx_apps_student ON public.applications(student_id);
CREATE INDEX IF NOT EXISTS idx_apps_job ON public.applications(job_id);
CREATE INDEX IF NOT EXISTS idx_interviews_app ON public.interviews(application_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON public.notifications(user_id, is_read);

-- ---------- signup trigger ----------
-- Creates profile + empty student_details on signup. Accepts role 'recruiter'
-- from signup metadata (with company name). 'admin' from client metadata is
-- ignored so admin privileges can never be self-assigned.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  requested_role text := lower(coalesce(new.raw_user_meta_data->>'role', 'student'));
  actual_role text := CASE WHEN requested_role = 'recruiter' THEN 'recruiter' ELSE 'student' END;
  company_name text := nullif(trim(coalesce(new.raw_user_meta_data->>'company_name', '')), '');
  new_company_id uuid := null;
BEGIN
  IF actual_role = 'recruiter' AND company_name IS NOT NULL THEN
    INSERT INTO public.companies (name, created_by)
    VALUES (company_name, new.id)
    ON CONFLICT (name) DO UPDATE SET updated_at = now()
    RETURNING id INTO new_company_id;
  END IF;

  INSERT INTO public.profiles (id, role, full_name, email, company_id)
  VALUES (
    new.id,
    actual_role,
    coalesce(nullif(trim(new.raw_user_meta_data->>'full_name'), ''), split_part(new.email, '@', 1)),
    new.email,
    new_company_id
  );

  INSERT INTO public.student_details (user_id) VALUES (new.id);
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
    VALUES (
      new.student_id,
      'Application update',
      'Your application status is now: ' || new.status
    );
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
    'Your interview is on ' || to_char(new.scheduled_at, 'Mon DD, YYYY at HH12:MI AM') ||
    ' · ' || new.venue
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

-- grants. profiles.role is intentionally NOT grantable to authenticated:
-- users can never change their own role. Role changes happen via the
-- dashboard/service key only.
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

-- profiles: read own, or admin, or recruiter reading applicants to own company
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

-- companies: public read; recruiters insert/update own; admin full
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

-- jobs: public read of active jobs; recruiters manage own company's jobs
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

-- applications: student sees own + can apply while job is open;
-- recruiter sees/manages applications to own company's jobs; admin all.
-- Students get NO update or delete policy: they cannot change status.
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

-- notifications: strictly own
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

-- placement_records: public read, admin write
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

-- ---------- seed: companies ----------
INSERT INTO public.companies (name, industry, location, website, hr_name, hr_email, description) VALUES
  ('Google', 'Technology', 'Bengaluru', 'https://google.com', 'Campus Team', 'campus@google.example.com', 'Building products that help billions of people find information and connect.'),
  ('Microsoft', 'Technology', 'Hyderabad', 'https://microsoft.com', 'Rahul Malhotra', 'recruitment@microsoft.example.com', 'Empowering every person and organization on the planet to achieve more.'),
  ('TCS', 'IT Services', 'Pune', 'https://tcs.com', 'Talent Acquisition', 'talent@tcs.example.com', 'A global leader in IT services, consulting, and business solutions.'),
  ('Infosys', 'IT Services', 'Bengaluru', 'https://infosys.com', 'Careers Team', 'careers@infosys.example.com', 'Next-generation digital services and consulting for a changing world.'),
  ('Amazon', 'Technology', 'Bengaluru', 'https://amazon.com', 'University Programs', 'university@amazon.example.com', 'Innovating on behalf of customers through technology and commerce.'),
  ('Deloitte', 'Consulting', 'Mumbai', 'https://deloitte.com', 'Campus Hiring', 'campus.hiring@deloitte.example.com', 'Making an impact that matters through technology and consulting.')
ON CONFLICT (name) DO NOTHING;

-- ---------- seed: jobs ----------
INSERT INTO public.jobs
  (company_id, title, description, job_type, salary, location, min_cgpa, min_tenth, min_twelfth, max_backlogs, eligible_branches, graduation_year, required_skills, deadline)
SELECT c.id, v.title, v.description, v.job_type, v.salary, v.location, v.min_cgpa, v.min_tenth, v.min_twelfth, v.max_backlogs, v.branches::text[], v.grad_year, v.skills::text[], v.deadline::date
FROM (VALUES
  ('Google', 'Software Engineer', 'Build scalable products and solve complex engineering challenges alongside the Google engineering team.', 'Full-time', '18-24 LPA', 'Bengaluru', 8.0, 80, 75, 0, NULL, 2027, ARRAY['DSA','Python','Java'], '2026-12-15'),
  ('Microsoft', 'Associate Software Engineer', 'Develop cloud-first applications and collaborate with global teams to create meaningful software.', 'Full-time', '16-20 LPA', 'Hyderabad', 7.5, 75, 70, 0, NULL, 2027, ARRAY['C++','DSA','Azure'], '2026-12-18'),
  ('TCS', 'Graduate Engineer Trainee', 'Start your technology career with hands-on training, client projects, and a structured mentorship programme.', 'Full-time', '7-9 LPA', 'Pune', 6.5, 60, 60, 0, NULL, 2027, ARRAY['Java','SQL','Aptitude'], '2026-12-20'),
  ('Infosys', 'Systems Engineer', 'Join enterprise digital transformation projects and develop your technical expertise across industries.', 'Full-time', '6-8 LPA', 'Bengaluru', 6.0, 60, 60, 1, NULL, 2027, ARRAY['Python','SQL','OOP'], '2026-12-22'),
  ('Amazon', 'Software Development Intern', 'Work on real customer problems with an experienced software development team during a six-month internship.', 'Internship', '60000 / month', 'Bengaluru', 7.5, 70, 70, 0, NULL, 2027, ARRAY['DSA','Java','C++'], '2026-12-12'),
  ('Deloitte', 'Technology Analyst', 'Help clients solve technology challenges through data analysis, consulting, and digital solutions.', 'Full-time', '8-10 LPA', 'Mumbai', 7.0, 70, 65, 0, ARRAY['Computer Science','Information Technology','Electronics'], 2027, ARRAY['SQL','Analytics','Python'], '2026-12-24')
) AS v(company, title, description, job_type, salary, location, min_cgpa, min_tenth, min_twelfth, max_backlogs, branches, grad_year, skills, deadline)
JOIN public.companies c ON c.name = v.company
WHERE NOT EXISTS (SELECT 1 FROM public.jobs j WHERE j.title = v.title AND j.company_id = c.id);

-- ---------- seed: placement records ----------
INSERT INTO public.placement_records (student_name, company_name, job_title, package_lpa, department, graduation_year, placed_on)
SELECT v.student_name, v.company, v.role, v.lpa, v.dept, 2026, v.placed::date
FROM (VALUES
  ('Ananya Patel', 'Microsoft', 'Software Engineer', 18.5, 'Information Technology', '2026-05-10'),
  ('Priya Singh', 'Google', 'Software Engineer', 21.0, 'Computer Science', '2026-04-22'),
  ('Ishita Rao', 'Amazon', 'SDE Intern → Full-time', 19.5, 'Information Technology', '2026-05-02'),
  ('Vikram Nair', 'TCS', 'Assistant System Engineer', 7.5, 'Electronics', '2026-03-18'),
  ('Harsh Yadav', 'Deloitte', 'Technology Analyst', 9.0, 'Mechanical', '2026-04-05'),
  ('Divya Menon', 'Infosys', 'Systems Engineer', 6.8, 'Electrical', '2026-03-30'),
  ('Arjun Reddy', 'TCS', 'Assistant System Engineer', 7.5, 'Civil', '2026-04-12'),
  ('Nikita Joshi', 'Deloitte', 'Business Analyst', 9.2, 'Computer Science', '2026-05-16')
) AS v(student_name, company, role, lpa, dept, placed)
WHERE NOT EXISTS (
  SELECT 1 FROM public.placement_records r
  WHERE r.student_name = v.student_name AND r.company_name = v.company
);
