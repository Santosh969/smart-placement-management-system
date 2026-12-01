import { useEffect } from 'react';
import { Link } from '@tanstack/react-router';
import { ArrowLeft, IndianRupee, MapPin, Clock3, CircleCheck } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { AppShell, PageHeading, EmptyState } from './shell';
import { CompanyLogo } from './public';
import { usePlacement } from './store';
import { eligibleForJob } from '@/lib/placement-data';

export function JobDetailsPage({ jobId }: { jobId: string }) {
  const { jobs, companies, applications, profile, apply } = usePlacement();
  const job = jobs.find(j => String(j.id) === jobId);
  useEffect(() => { if (job) window.__lovableEvents?.track?.('project.job_viewed', { company: job.company, job_type: job.type }); }, [job?.id]);
  if (!job) return <AppShell><EmptyState title="Job no longer available" description="This opening may have been removed."/><Button asChild variant="outline"><Link to="/jobs"><ArrowLeft/>Back to jobs</Link></Button></AppShell>;
  const company = companies.find(c => c.name === job.company);
  const eligible = eligibleForJob(job, profile);
  const applied = applications.some(a => a.jobId === job.id);
  return <AppShell><Button asChild variant="ghost" className="mb-5"><Link to="/jobs"><ArrowLeft/>All opportunities</Link></Button><PageHeading title={job.title} description={`${job.company} · ${job.type}`} action={<CompanyLogo name={job.company}/>}/>
    <div className="job-meta text-sm mb-8"><span><IndianRupee size={16}/>{job.salary}</span><span><MapPin size={16}/>{job.location}</span><span><Clock3 size={16}/>Apply by {job.deadline}</span></div>
    <div className="grid gap-8 lg:grid-cols-[minmax(0,2fr)_minmax(240px,1fr)]"><section className="space-y-7"><div><h2 className="font-bold text-lg mb-3">About the role</h2><p className="text-sm leading-relaxed text-muted-foreground">{job.description}</p></div><div><h2 className="font-bold text-lg mb-3">What you’ll do</h2><ul className="list-disc pl-5 text-sm leading-8 text-muted-foreground"><li>Collaborate with the {job.company} team on real-world projects.</li><li>Apply your technical skills to build, test, and improve solutions.</li><li>Participate in team reviews and learn from experienced mentors.</li></ul></div><div><h2 className="font-bold text-lg">Required skills</h2><div className="tags">{job.skills.map(s => <span className="tag" key={s}>{s}</span>)}</div></div><div><h2 className="font-bold text-lg mb-3">Selection process</h2><p className="text-sm leading-relaxed text-muted-foreground">Application review → Online assessment → Technical interview → HR discussion → Offer</p></div><div><h2 className="font-bold text-lg mb-3">About {job.company}</h2><p className="text-sm leading-relaxed text-muted-foreground">{company?.description ?? `${job.company} is hiring graduates for its campus recruitment programme.`}</p></div></section>
    <aside className="border-l border-border pl-6 space-y-5"><h2 className="font-bold text-lg">Eligibility</h2><p className="text-sm">Minimum CGPA: <strong>{job.cgpa}</strong></p><p className="text-sm">Maximum active backlogs: <strong>{job.backlogs}</strong></p><p className="text-sm text-muted-foreground">Your CGPA: {profile.cgpa} · Backlogs: {profile.backlogs}</p><p className={`text-sm flex items-center gap-2 ${eligible ? 'text-success' : 'text-warning'}`}><CircleCheck size={17}/>{eligible ? 'You meet the academic criteria' : 'Academic criteria not met'}</p><Button className="w-full" disabled={applied || !eligible} onClick={() => apply(job.id)}>{applied ? 'Applied' : eligible ? 'Apply now' : 'Not eligible'}</Button><Button asChild variant="outline" className="w-full"><Link to={applied ? '/applications' : '/profile'}>{applied ? 'Track application' : 'Review academic details'}</Link></Button></aside></div>
  </AppShell>;
}