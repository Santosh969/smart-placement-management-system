/*
# Placement portal — part 1: tables, indexes, seed data

1. New Tables
- profiles (id = auth.users.id; role: student|admin|recruiter; company_id for recruiters)
- student_details (1:1 academic profile: CGPA, 10th/12th %, backlogs, skills, resume path, ...)
- companies (name unique, industry, location, website, HR contacts)
- jobs (eligibility criteria: min CGPA/10th/12th, branches, grad year, backlogs, skills; deadline; is_active)
- applications (unique per job+student; status: Applied...Selected/Rejected)
- interviews (per application; scheduled_at, type, venue, instructions)
- notifications (per user; read flag)
- placement_records (public analytics: student, company, package, department, year)

2. Security
- RLS enabled on all tables in part 2 (policies live there).
- No data grants yet; part 2 grants minimum needed.

3. Seed data
- 6 demo companies, 6 demo jobs (matching the original app's sample data),
  8 placement records for the public statistics page. Seeding is idempotent
  (ON CONFLICT / NOT EXISTS guards).
*/

CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role text NOT NULL DEFAULT 'student' CHECK (role IN ('student','admin','recruiter')),
  full_name text NOT NULL DEFAULT '',
  email text NOT NULL DEFAULT '',
  phone text DEFAULT '',
  avatar_url text,
  company_id uuid,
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
  created_by uuid,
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
  posted_by uuid,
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
  created_by uuid,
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
  student_id uuid,
  student_name text NOT NULL,
  company_name text NOT NULL,
  job_title text DEFAULT '',
  package_lpa numeric(6,2) NOT NULL DEFAULT 0,
  department text DEFAULT '',
  graduation_year int NOT NULL DEFAULT 2027,
  placed_on date NOT NULL DEFAULT CURRENT_DATE,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_jobs_company ON public.jobs(company_id);
CREATE INDEX IF NOT EXISTS idx_jobs_active ON public.jobs(is_active);
CREATE INDEX IF NOT EXISTS idx_apps_student ON public.applications(student_id);
CREATE INDEX IF NOT EXISTS idx_apps_job ON public.applications(job_id);
CREATE INDEX IF NOT EXISTS idx_interviews_app ON public.interviews(application_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON public.notifications(user_id, is_read);

-- add FKs now that both sides exist (kept idempotent)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'profiles_company_id_fkey'
  ) THEN
    ALTER TABLE public.profiles
      ADD CONSTRAINT profiles_company_id_fkey
      FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;
  END IF;
END $$;

-- seed companies
INSERT INTO public.companies (name, industry, location, website, hr_name, hr_email, description) VALUES
  ('Google', 'Technology', 'Bengaluru', 'https://google.com', 'Campus Team', 'campus@google.example.com', 'Building products that help billions of people find information and connect.'),
  ('Microsoft', 'Technology', 'Hyderabad', 'https://microsoft.com', 'Rahul Malhotra', 'recruitment@microsoft.example.com', 'Empowering every person and organization on the planet to achieve more.'),
  ('TCS', 'IT Services', 'Pune', 'https://tcs.com', 'Talent Acquisition', 'talent@tcs.example.com', 'A global leader in IT services, consulting, and business solutions.'),
  ('Infosys', 'IT Services', 'Bengaluru', 'https://infosys.com', 'Careers Team', 'careers@infosys.example.com', 'Next-generation digital services and consulting for a changing world.'),
  ('Amazon', 'Technology', 'Bengaluru', 'https://amazon.com', 'University Programs', 'university@amazon.example.com', 'Innovating on behalf of customers through technology and commerce.'),
  ('Deloitte', 'Consulting', 'Mumbai', 'https://deloitte.com', 'Campus Hiring', 'campus.hiring@deloitte.example.com', 'Making an impact that matters through technology and consulting.')
ON CONFLICT (name) DO NOTHING;

-- seed jobs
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

-- seed placement records
INSERT INTO public.placement_records (student_name, company_name, job_title, package_lpa, department, graduation_year, placed_on)
SELECT v.student_name, v.company, v.role, v.lpa, v.dept, 2026, v.placed::date
FROM (VALUES
  ('Ananya Patel', 'Microsoft', 'Software Engineer', 18.5, 'Information Technology', '2026-05-10'),
  ('Priya Singh', 'Google', 'Software Engineer', 21.0, 'Computer Science', '2026-04-22'),
  ('Ishita Rao', 'Amazon', 'SDE Intern to Full-time', 19.5, 'Information Technology', '2026-05-02'),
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
