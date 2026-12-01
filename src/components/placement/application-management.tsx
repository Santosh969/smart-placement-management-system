import { useState } from 'react';
import { Link } from '@tanstack/react-router';
import { Eye, Star, CalendarClock } from 'lucide-react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { AppShell, PageHeading, SearchBox, EmptyState } from './shell';
import { StatusBadge } from './public';
import { usePlacement } from './store';
import { students, initials, type ApplicationStatus } from '@/lib/placement-data';
import { applicationStatuses, visibleCandidates, type CandidateApplication } from '@/lib/placement-workflows';

export function ApplicationManagement({ role = 'Admin' }: { role?: 'Admin' | 'Recruiter' }) {
  const { candidateApplications, jobs, updateApplication } = usePlacement();
  const [search, setSearch] = useState('');
  const [status, setStatus] = useState('All statuses');
  const [selected, setSelected] = useState<CandidateApplication | null>(null);
  const list = visibleCandidates(candidateApplications, role, jobs.filter(j => j.company === 'Microsoft').map(j => j.id)).filter(a => {
    const student = students.find(s => s.id === a.studentId); const job = jobs.find(j => j.id === a.jobId);
    return job && `${student?.name} ${student?.branch} ${job.title} ${job.company}`.toLowerCase().includes(search.toLowerCase()) && (status === 'All statuses' || status === a.status);
  });
  const student = students.find(s => s.id === selected?.studentId);
  return <AppShell role={role}><PageHeading title={role === 'Admin' ? 'Manage applications' : 'Applicants'} description="Review campus candidates and their progress through recruitment." action={<Button asChild variant="outline"><Link to={role === 'Admin' ? '/admin/interviews' : '/recruiter/interviews'}><CalendarClock/>Interview schedule</Link></Button>}/>
    <div className="filter-bar"><SearchBox value={search} onChange={setSearch} label="Search applicants" placeholder="Search candidate, branch, company, or role…"/><select className="field-input filter-select" aria-label="Filter application status" value={status} onChange={e => setStatus(e.target.value)}><option>All statuses</option>{applicationStatuses.map(s => <option key={s}>{s}</option>)}</select></div>
    <p className="result-count">{list.length} applications</p><div className="panel">{list.length ? <div className="table-wrap"><table className="data-table"><thead><tr><th>Candidate</th><th>Company & role</th><th>CGPA</th><th>Status</th><th>Actions</th></tr></thead><tbody>{list.map(a => { const s = students.find(s => s.id === a.studentId); const j = jobs.find(j => j.id === a.jobId); if (!s || !j) return null; return <tr key={a.id}><td><div className="table-person"><span className="user-avatar">{initials(s.name)}</span><div><strong>{s.name}</strong><p>{s.branch}</p></div></div></td><td>{j.title}<p className="text-muted-foreground mt-1">{j.company}</p></td><td>{s.cgpa}</td><td><StatusBadge status={a.status}/></td><td><div className="flex gap-2 items-center"><Button size="icon" variant="ghost" aria-label={`View ${s.name} application at ${j.company}`} title="View application" onClick={() => setSelected(a)}><Eye/></Button>{role === 'Recruiter' ? <Button size="sm" disabled={!['Applied','Under review'].includes(a.status)} variant="outline" onClick={() => { updateApplication(a.id, 'Shortlisted'); window.__lovableEvents?.track?.('project.candidate_shortlisted', { company: j.company, branch: s.branch }); toast.success(`${s.name} shortlisted`); }}><Star/>{['Applied','Under review'].includes(a.status) ? 'Shortlist' : a.status}</Button> : <select className="field-input w-auto" aria-label={`Status for ${s.name} at ${j.company}`} value={a.status} onChange={e => { const next = e.target.value as ApplicationStatus; if (next === 'Interview scheduled') { setSelected(a); toast.info('Use Interview schedule to set a date and venue.'); return; } updateApplication(a.id, next); toast.success('Application status updated'); }}>{applicationStatuses.map(s => <option key={s}>{s}</option>)}</select>}</div></td></tr>; })}</tbody></table></div> : <EmptyState title="No matching applications" description="Adjust the search or status filter."/>}</div>
    <Dialog open={!!selected} onOpenChange={() => setSelected(null)}><DialogContent>{selected && student && <><DialogHeader><DialogTitle>{student.name} · Application</DialogTitle></DialogHeader><div className="space-y-3 text-sm"><p>{student.email}</p><p>{student.branch} · CGPA {student.cgpa}</p><p><strong>Skills:</strong> {student.skills}</p><p><strong>Role:</strong> {jobs.find(j => j.id === selected.jobId)?.title}</p><p><strong>Applied:</strong> {selected.date}</p><StatusBadge status={candidateApplications.find(a => a.id === selected.id)?.status ?? selected.status}/></div><Button asChild className="mt-4"><Link to={role === 'Admin' ? '/admin/interviews' : '/recruiter/interviews'}><CalendarClock/>Schedule interview</Link></Button></>}</DialogContent></Dialog>
  </AppShell>;
}