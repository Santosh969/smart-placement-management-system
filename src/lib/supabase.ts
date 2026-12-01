import { createClient } from '@supabase/supabase-js';

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL as string;
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY as string;

if (!supabaseUrl || !supabaseAnonKey) {
  throw new Error('Supabase is not configured. Set VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY.');
}

export const supabase = createClient(supabaseUrl, supabaseAnonKey, {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
  },
});

export type AppRole = 'student' | 'admin' | 'recruiter';

export type Profile = {
  id: string;
  role: AppRole;
  full_name: string;
  email: string;
  phone: string;
  avatar_url: string | null;
  company_id: string | null;
};

export type StudentDetails = {
  user_id: string;
  enrollment_no: string | null;
  college: string | null;
  department: string | null;
  branch: string | null;
  course: string | null;
  graduation_year: number | null;
  cgpa: number | null;
  tenth_pct: number | null;
  twelfth_pct: number | null;
  diploma_pct: number | null;
  backlogs: number | null;
  skills: string | null;
  certifications: string | null;
  projects: string | null;
  linkedin_url: string | null;
  github_url: string | null;
  resume_path: string | null;
};

export type Company = {
  id: string;
  name: string;
  industry: string;
  location: string;
  website: string;
  logo_url: string | null;
  hr_name: string;
  hr_email: string;
  hr_phone: string;
  description: string;
};

export type Job = {
  id: string;
  company_id: string;
  title: string;
  description: string;
  job_type: 'Full-time' | 'Internship';
  salary: string;
  location: string;
  min_cgpa: number;
  min_tenth: number;
  min_twelfth: number;
  max_backlogs: number;
  eligible_branches: string[] | null;
  graduation_year: number | null;
  required_skills: string[];
  deadline: string;
  is_active: boolean;
  company?: Company;
};

export type ApplicationStatus =
  | 'Applied'
  | 'Under review'
  | 'Shortlisted'
  | 'Interview scheduled'
  | 'Selected'
  | 'Rejected';

export type Application = {
  id: string;
  job_id: string;
  student_id: string;
  status: ApplicationStatus;
  applied_at: string;
  updated_at: string;
  job?: Job;
};

export type Interview = {
  id: string;
  application_id: string;
  scheduled_at: string;
  interview_type: string;
  venue: string;
  instructions: string;
};

export type Notification = {
  id: string;
  user_id: string;
  title: string;
  body: string;
  is_read: boolean;
  created_at: string;
};

export type PlacementRecord = {
  id: string;
  student_name: string;
  company_name: string;
  job_title: string;
  package_lpa: number;
  department: string;
  graduation_year: number;
  placed_on: string;
};
