import { createContext, useContext, useState, type ReactNode } from 'react';
import { initialJobs, initialCompanies, initialApplications, initialProfile, type Role, type Job, type Company, type Application, type ApplicationStatus } from '@/lib/placement-data';
import { toast } from 'sonner';
function usePlacementState() {
 const [role, setRole] = useState<Role>('Student');
 const [profile, setProfile] = useState(initialProfile);
 const [jobs, setJobs] = useState<Job[]>(initialJobs);
 const [companies, setCompanies] = useState<Company[]>(initialCompanies);
 const [applications, setApplications] = useState<Application[]>(initialApplications);
 const [candidateStatuses, setCandidateStatuses] = useState<Record<string, ApplicationStatus>>({ SP2023001: 'Under review', SP2023002: 'Shortlisted', SP2023003: 'Under review', SP2023004: 'Interview scheduled' });
 const apply = (jobId: number) => { if (applications.some(a => a.jobId === jobId)) return; setApplications(prev => [...prev, { id: Date.now(), jobId, status: 'Applied', date: 'Dec 01, 2026', interview: 'Not scheduled' }]); const job = jobs.find(j => j.id === jobId); window.__lovableEvents?.track?.('project.job_application_submitted', { company: job?.company ?? 'unknown', job_type: job?.type ?? 'unknown' }); toast.success('Application submitted successfully'); };
 return { role, setRole, profile, setProfile, jobs, setJobs, companies, setCompanies, applications, setApplications, apply, candidateStatuses, setCandidateStatuses };
}
type Store = ReturnType<typeof usePlacementState>;
const PlacementContext = createContext<Store | null>(null);
export function PlacementProvider({ children }: { children: ReactNode }) { const state = usePlacementState(); return <PlacementContext.Provider value={state}>{children}</PlacementContext.Provider>; }
export function usePlacement() { const store = useContext(PlacementContext); if (!store) throw new Error('PlacementProvider is required'); return store; }
