import { createContext, useContext, useState, useEffect, type ReactNode } from 'react';
import { initialJobs, initialCompanies, initialProfile, eligibleForJob, type Role, type Job, type Company, type ApplicationStatus } from '@/lib/placement-data';
import { initialCandidateApplications, resumeError, type CandidateApplication } from '@/lib/placement-workflows';
import { toast } from 'sonner';
function usePlacementState() {
 const [role, setRole] = useState<Role>('Student');
 const [profile, setProfile] = useState(initialProfile);
 const [jobs, setJobs] = useState<Job[]>(initialJobs);
 const [companies, setCompanies] = useState<Company[]>(initialCompanies);
 const [candidateApplications, setCandidateApplications] = useState<CandidateApplication[]>(initialCandidateApplications);
 const [candidateStatuses, setCandidateStatuses] = useState<Record<string, string>>({});
 const applications = candidateApplications.filter(a => a.studentId === 'SP2023001');
 const [resumeFile, setResumeFile] = useState<File | null>(null);
 const [resumeUrl, setResumeUrl] = useState('');
 useEffect(() => { if (!resumeFile) { setResumeUrl(''); return; } const url = URL.createObjectURL(resumeFile); setResumeUrl(url); return () => URL.revokeObjectURL(url); }, [resumeFile]);
 const uploadResume = (file: File) => { const error = resumeError(file); if (error) { toast.error(error); return false; } setResumeFile(file); setProfile(p => ({ ...p, resume: file.name })); toast.success('Resume uploaded successfully'); return true; };
 const removeResume = () => { setResumeFile(null); setProfile(p => ({ ...p, resume: '' })); toast.success('Resume removed'); };
 const updateApplication = (id: number, status: ApplicationStatus, interview?: string) => setCandidateApplications(prev => prev.map(a => a.id === id ? { ...a, status, interview: interview ?? (status === 'Interview scheduled' ? a.interview : 'Not scheduled') } : a));
 const apply = (jobId: number) => { const job = jobs.find(j => j.id === jobId); if (!job || applications.some(a => a.jobId === jobId)) return; if (!eligibleForJob(job, profile)) { toast.error('Your academic details do not meet this job’s eligibility requirements.'); return; } setCandidateApplications(prev => prev.some(a => a.studentId === 'SP2023001' && a.jobId === jobId) ? prev : [...prev, { id: Date.now(), studentId: 'SP2023001', jobId, status: 'Applied', date: 'Dec 01, 2026', interview: 'Not scheduled' }]); window.__lovableEvents?.track?.('project.job_application_submitted', { company: job.company, job_type: job.type }); toast.success('Application submitted successfully'); };
 return { role, setRole, profile, setProfile, jobs, setJobs, companies, setCompanies, applications, apply, candidateApplications, updateApplication, candidateStatuses, setCandidateStatuses, resumeFile, resumeUrl, uploadResume, removeResume };
}
type Store = ReturnType<typeof usePlacementState>;
const PlacementContext = createContext<Store | null>(null);
export function PlacementProvider({ children }: { children: ReactNode }) { const state = usePlacementState(); return <PlacementContext.Provider value={state}>{children}</PlacementContext.Provider>; }
export function usePlacement() { const store = useContext(PlacementContext); if (!store) throw new Error('PlacementProvider is required'); return store; }
